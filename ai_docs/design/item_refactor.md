# Item refactor: stat lines with the new combat stats (design, 2026-12-08)

**Status: built** (2026-12-08, branch `feat/item-refactor`): every line of section 2 is in the map as written; what the build
had to decide on its own is in section 6. The rules as built are in `systems/game_systems.md` ("Item Value Points").

Owner's task (vault backlog): "Рефакторинг предметов: разнообразные и интересные сочетания статов вместо «+100 HP, +2 брони» /
«+100 маны, +2 INT»; новые статы (Critical Chance, Critical Damage, Spell Critical Chance, Spell Critical Damage, Casting
Speed, Dodge, Parry) в бюджете VP, цены за стат, тултипы". Prices and limits: the table the owner accepted on 2026-12-08
(`Restoria ORPG/3 Предметы/Система VP.md`, "Предложение: цены новых статов"). Design only: nothing in `map/` or `src/`
is changed by this document. Every new line below was checked by a script against the budget window, the 2-4 stat rule,
the at-most-two-new-stats rule, the slot table, the per-item limits and the armor cap (zero violations).

## 1. Principles

**Archetype lines** (what a stat line is built from):

| Archetype | Classes | Line |
|---|---|---|
| Physical damage | Berserk, Archer, Sniper, Herald, Rider, Soul Warden | Damage, primary attribute, Attack Speed, Critical Chance, Critical Damage |
| Caster | Mage, Warlock, Shaman, Druid, Cursed, Sorcerer, Overlord, Seer, Damned | Spell Power, Intelligence, Spell Critical Chance / Damage, Casting Speed, Mana Regeneration |
| Healer | Enchantress, Druid, Prophet, Keeper, Warcrafter | Heal Power, Intelligence, Spell Critical Chance / Damage (heals roll the spell pair), Mana Regeneration |
| Tank | Knight, Defender | Armor, Strength, Health, Health Regeneration, Parry, Dodge |
| Hybrid | Paladin (Holy Shock and heals are spell hits; attacks are physical), Fallen (physical) | tank line plus Critical Chance (Fallen) or Spell Critical Chance (Paladin) |

**Rules as applied.**
- Prices: the existing ones plus Critical Chance 8, Critical Damage 2, Spell Critical Chance 6, Spell Critical Damage
  1.5, Casting Speed 2, Dodge 5, Parry 5 VP per 1 %. Limits per item: floor(2 + level / 10) % for the four chances,
  floor(10 + level / 2) % for the two damages, floor(5 + level / 5) % for Casting Speed (the note's example "20 % at
  level 25" is the rounded figure; the floor is 22, no line here goes above 20 at 25 anyway).
- Slot words read as: *physical weapon* = a one-hand weapon with Damage, a two-hander, a bow (shield slot) and arrows
  (one-hand slot); *magic weapon* = a one-hand weapon with Spell or Heal Power; *orb* = a caster item in the shield slot
  (orb, censer, Heartwood); *heavy armor* = head, chest, belt of the STR / tank line; *light armor* = head, chest, belt of
  the AGI line. Parry goes on melee weapons only (no bow parries); gloves count as gloves, not armor (no Dodge / Parry).
- Budget window: ±10 % or ±20 VP, whichever is smaller. Two-handers 1.8 x (`game_systems.md`), with the one-item limits
  (not 1.8 x: that is the Berserk brake). Uniques: 6 x level - 42 below level 50 (the vault rule, Cospar 168, Seal 180,
  Collar 204, Frostrage 228), Grif's level 55 uniques at the budget of level 60 (250, two-hand 450) as
  `tests/deadly_way_items_test.py` already checks them.
- New stats only from level 25; at most two new stats per item; 2-4 stats; round numbers.

**How the lines were chosen.**
1. Slot rule breaks of the old lines were removed on the way: Damage on gloves (Ghoulfang Grips), Attack Speed on a
   chest (Ghoulhide Jerkin).
2. A new stat is paid for first with flat Mana or Health (the stats a "+250 Mana" stick is made of), not with the
   archetype's key stat: tanks keep their Armor on the shields and helms at 40-50 (a first draft paid Parry with Armor and
   lost 12 % effective health against physical skills), physical weapons keep their Damage (Damage at 3 VP is the best
   damage buy; trading it for crit lowers every hero without innate crit).
3. "Resource + matching attribute" sticks (`+250 Mana, +10 INT`, `+300 HP, +12 STR`, `+15 STR, +10 % Attack Speed`)
   get a third and fourth idea: Mana Regeneration instead of a pool, a crit pair, an avoidance stat.
4. In one band two items of the same slot never carry the same set of stat kinds (checked by script).
5. Kept as they are (already distinctive, or pinned elsewhere): Runebound Amulet, Roadwarden Hauberk, Frostbound
   Cuirass, Bulwark Plate (the three tank chests are the "armor + regeneration" piece of their sets), Signet of the
   Frozen Heart (also the item `hero_stats_tier2_swap` carries across the swap), Packleader's Grips, Mourning Robe, and
   the uniques Cospar's Gilded Sabre (its Parry 10 % above the limit is its special), Collar of the Hound, Frostrage,
   Ring of the Withered Grove.
6. Below level 25 only the plain two-stat sticks of the owner's kind changed, with old stats only, keeping the item's
   current VP (the level 5-10 items are far above their budget and were never rebalanced: open question 1).

Never changed: name, level, slot, rawcode, icon, gold, set membership, source, unique effects.

## 2. Catalogue of changes

Columns: rawcode, item (level, slot, source), old line → new line, VP old → new against the window, intent.
Sources: shop `n016` Pilgrim Dray, `n01B` Frozen Valley vendor, `n5Q0` Gravewatch Quartermaster; "X gear" = boss X's gear
slot; creep rawcodes as in `drops.lua`.

### Band 25 (budget 110, window 99-121; two-hand 198, 178-218)

| Item | Old → new | VP | Intent |
|---|---|---|---|
| `I02Z` Ironclad Bastion (25, shield, Noaru gear) | +4 Armor, +5 Strength, +100 Health → **+4 Armor, +100 Health, +4% Parry** | 110 → 110 | first Parry shield: the tank line starts here |
| `I030` Bladestorm Edge (25, one-hand, Noaru gear) | +20 Damage, +5 Agility, +3% Attack Speed → **+20 Damage, +3% Attack Speed, +3% Critical Chance** | 110 → 114 | fast blade with a first crit |
| `I031` Starweave Scepter (25, one-hand, shop `n016`) | +6% Spell Power, +100 Mana, +1 Mana Regeneration → **+6% Spell Power, +3% Spell Critical Chance, +10% Casting Speed, +1 Mana Regeneration** | 115 → 113 | the caster's starter wand shows all three caster stats |
| `I032` Dawnlight Chalice (25, neck, shop `n016`) | +8 Intelligence, +75 Mana, +1 Mana Regeneration, +100 Health → **+4% Heal Power, +3% Spell Critical Chance, +2 Mana Regeneration, +5 Intelligence** | 107 → 108 | a chalice is a healer's neck |
| `I034` Windstrider Boots (25, boots, shop `n016`) | +5 Movement Speed, +5 Agility, +150 Health → **+5 Movement Speed, +8 Agility, +4% Dodge** | 115 → 102 | evasive AGI boots |
| `I042` Executioner's Greataxe (25, two-hand, shop `n016`) | +40 Damage, +12 Strength, +3% Attack Speed → **+40 Damage, +5 Strength, +3% Critical Chance, +20% Critical Damage** | 198 → 204 | an executioner's axe hits rarely and hard |

Unchanged: `I033` Runebound Amulet (+5 All Stats, +100 Health, +5 Health Regeneration, 105).

### Band 30 (budget 130, window 117-143) — the three Bandit Camps sets

| Item | Old → new | VP | Intent |
|---|---|---|---|
| `I588` Roadwarden Bulwark (30, shield, Cospar gear, quest) | +5 Armor, +150 Health, +3 Strength → **+4 Armor, +150 Health, +5% Parry** | 132 → 130 | Roadwarden = the Parry set |
| `I590` Roadwarden Helm (30, head, craft) | +10 Strength, +150 Health, +3 Armor → **+8 Strength, +150 Health, +2 Armor, +4% Parry** | 130 → 127 | second Parry piece, 9 % from the set |
| `I589` Highwayman's Dirk (30, one-hand, Cospar gear, quest) | +20 Damage, +8 Agility, +4% Attack Speed → **+20 Damage, +4% Critical Chance, +20% Critical Damage** | 132 → 132 | a dirk is the crit weapon |
| `I58C` Highwayman's Gloves (30, gloves, Cospar gear, quest) | +10 Agility, +6% Attack Speed, +100 Health → **+8 Agility, +5% Attack Speed, +3% Critical Chance, +100 Health** | 130 → 136 | speed plus a crit on the rogue's hands |
| `I592` Highwayman's Softsteps (30, boots, craft) | +5 Movement Speed, +10 Agility, +150 Health → **+5 Movement Speed, +12 Agility, +5% Dodge** | 135 → 123 | the rogue dodges instead of tanking |
| `I58A` Exile's Prayer Orb (30, orb, Cospar gear, quest) | +3% Spell Power, +3% Heal Power, +8 Intelligence, +100 Mana → **+3% Spell Power, +3% Heal Power, +4% Spell Critical Chance, +10 Intelligence** | 132 → 124 | the mixed orb crits both damage and heals |
| `I58B` Exile's Vestments (30, chest, Cospar gear, quest) | +10 Intelligence, +150 Mana, +100 Health → **+8 Intelligence, +100 Mana, +2 Mana Regeneration, +100 Health** | 130 → 132 | robe that keeps a priest casting (regeneration over pool) |
| `I591` Exile's Prayer Beads (30, neck, craft) | +5% Spell Power, +10 Intelligence, +100 Mana → **+5% Spell Power, +4% Spell Critical Chance, +20% Spell Critical Damage, +5 Intelligence** | 130 → 124 | the spell-crit neck |

Unchanged: `I58D` Roadwarden Hauberk (+4 Armor, +200 Health, +2 Health Regeneration, 130).
Set bonuses unchanged: Roadwarden (2: +2 Armor, +100 Health; 3: +8 Strength, +6 Health Regeneration), Highwayman's (2: +10
Damage, +8 Agility; 3: +4% Attack Speed, +3 Movement Speed: `A598` move speed trick stays), Exile's (2: +4% Heal Power, +60
Mana; 3: +3% Spell Power, +3% Heal Power).

### Band 35 (budget 150, window 135-165; two-hand 270, 250-290; uniques 168 / 180)

| Item | Old → new | VP | Intent |
|---|---|---|---|
| `I039` Rimeguard Helm (35, head, creep `n01A` `ndmu`, Balar gear) | +5 Armor, +8 Strength, +150 Health → **+4 Armor, +8 Strength, +100 Health, +5% Parry** | 152 → 147 | tank helm with Parry |
| `I03A` Frostfang Cleaver (35, one-hand, creep `ndmu`, Cronk gear) | +30 Damage, +8 Strength, +3% Attack Speed → **+30 Damage, +4% Critical Chance, +15% Critical Damage** | 152 → 152 | the fang bites: crit cleaver (Cospar's Sabre is the STR one) |
| `I03B` Glacial Spire (35, one-hand, Askara gear, craft) | +8% Spell Power, +10 Intelligence, +75 Mana → **+7% Spell Power, +5% Spell Critical Chance, +20% Spell Critical Damage, +5 Intelligence** | 150 → 150 | burst caster staff |
| `I03C` Wintersong Orb (35, orb, creep `ngh2`, Askara gear) | +8% Heal Power, +8 Intelligence, +100 Mana → **+8% Heal Power, +4% Spell Critical Chance, +2 Mana Regeneration, +5 Intelligence** | 152 → 154 | healer orb: crit heals, sustained mana |
| `I03D` Hoarfrost Treads (35, boots, Cronk gear, craft) | +10 Movement Speed, +5 Agility, +100 Health → **+10 Movement Speed, +4% Dodge, +100 Health** | 150 → 150 | the fast boots any class takes, now slippery |
| `I03F` Frostweave Hood (35, head, shop `n01B`) | +10 Intelligence, +250 Mana → **+12 Intelligence, +3 Mana Regeneration, +200 Health** | 140 → 153 | the owner's "+mana +INT" stick: a caster hood that survives and refills |
| `I03G` Glacier Mantle (35, cloak, shop `n01B`) | +12 Strength, +300 Health → **+10 Strength, +250 Health, +5% Dodge** | 138 → 140 | "+STR +HP" stick becomes the tank's Dodge cloak |
| `I043` Glacierbreaker Maul (35, two-hand, shop `n01B`) | +55 Damage, +15 Strength, +5% Attack Speed → **+55 Damage, +15 Strength, +5% Critical Chance** | 275 → 265 | heavy maul, crit chance only (no Critical Damage: Berserk brake) |
| `I03W` Seal of the Demoness (37, ring, unique, Askara 12 %) | +8% Spell Power, +12 Intelligence, +125 Mana → **+8% Spell Power, +12 Intelligence, +5% Spell Critical Chance, +50 Mana** | 178 → 178 | Hush procs on spell hits: crits feed the fantasy; effect unchanged |

Unchanged: `I03E` Signet of the Frozen Heart (+8 All Stats, +150 Health, +5 Health Regeneration, 150), `I597` Cospar's
Gilded Sabre (+30 Damage, +12 Strength, +3% Attack Speed, [Parry] 10 %, 168).

### Band 40 (budget 170, window 153-187; Collar 204)

| Item | Old → new | VP | Intent |
|---|---|---|---|
| `I03H` Rimehide Gauntlets (40, gloves, shop `n01B`) | +15 Strength, +10% Attack Speed → **+10 Strength, +8% Attack Speed, +6% Critical Chance** | 160 → 168 | two-stat stick becomes the STR fighter's crit gloves |
| `I03N` Frostbound Aegis (40, shield, creep `n01A`, Balar gear, craft) | +6 Armor, +200 Health, +5 Strength → **+6 Armor, +5 Strength, +100 Health, +6% Parry** | 170 → 170 | Parry paid with Health, Armor kept |
| `I03P` Frostbound Girdle (40, belt, Balar gear) | +12 Strength, +300 Health, +2 Armor → **+10 Strength, +250 Health, +2 Armor, +4% Parry** | 168 → 165 | 10 % Parry from the set |
| `I03Q` Askara's Shroud (40, chest, Askara gear) | +12 Intelligence, +200 Mana, +150 Health → **+15 Intelligence, +250 Health, +2 Mana Regeneration** | 173 → 165 | caster chest: INT, survival, regeneration |
| `I03R` Askara's Hushwand (40, one-hand, creep `n019`, Askara gear, craft) | +10% Spell Power, +10 Intelligence, +2 Mana Regeneration → **+9% Spell Power, +10% Casting Speed, +2 Mana Regeneration, +8 Intelligence** | 170 → 172 | the hushed wand casts fast |
| `I03S` Askara's Pendant (40, neck, Askara gear, craft) | +6% Spell Power, +10 Intelligence, +100 Mana, +2 Mana Regeneration → **+6% Spell Power, +5% Spell Critical Chance, +20% Spell Critical Damage, +10 Intelligence** | 170 → 160 | crit neck of the caster set |
| `I03T` Packleader's Longbow (40, bow, Cronk gear) | +30 Damage, +10 Agility, +4% Attack Speed → **+30 Damage, +8 Agility, +6% Critical Chance** | 170 → 170 | hunter's aimed shots |
| `I03U` Packleader's Arrows (40, arrows, creep `n019` `n01A`, Cronk gear, craft) | +25 Damage, +8 Agility, +6% Attack Speed → **+25 Damage, +6% Attack Speed, +15% Critical Damage** | 167 → 165 | broadheads: crits land harder |

Unchanged: `I03O` Frostbound Cuirass (+5 Armor, +250 Health, +4 Health Regeneration, 170), `I03V` Packleader's Grips (+12
Agility, +8% Attack Speed, +150 Health, 173), `I03X` Collar of the Hound (+15 Agility, +250 Health, +4 Armor, 195).
Set bonuses unchanged: Frostbound (2: +3 Armor, +150 Health; 3: +10 Strength, +8 Health Regeneration), Askara's (2: +5% Spell
Power, +100 Mana; 3: +4% Spell Power, +4% Heal Power), Packleader's (2: +15 Damage, +10 Agility; 3: +8 Agility, +5% Attack Speed).

### Band 45 (budget 190, window 171-209; two-hand 342, 322-362; Frostrage 228)

| Item | Old → new | VP | Intent |
|---|---|---|---|
| `I500` Gravewarden Helm (45, head, creep `n5C1` `n5C7`) | +6 Armor, +10 Strength, +200 Health → **+6 Armor, +10 Strength, +100 Health, +6% Parry** | 190 → 190 | tank helm, Armor kept |
| `I501` Ossuary Greataxe (45, two-hand, craft) | +60 Damage, +20 Strength, +8% Attack Speed → **+60 Damage, +20 Strength, +5% Critical Chance, +6% Parry** | 340 → 330 | the hybrid's (Fallen, Paladin) two-hander: hits and parries |
| `I502` Bonecarver (45, one-hand, creep `n5C1`, quest) | +35 Damage, +10 Strength, +4% Attack Speed → **+30 Damage, +8 Strength, +4% Critical Chance, +6% Parry** | 185 → 184 | the one-hand hybrid blade next to a shield |
| `I503` Deadeye Longbow (45, bow, creep `n5C4`) | +30 Damage, +12 Agility, +5% Attack Speed → **+30 Damage, +6% Critical Chance, +25% Critical Damage** | 188 → 188 | "Deadeye": the crit bow |
| `I504` Rotwood Staff (45, one-hand, craft, quest) | +9% Spell Power, +12 Intelligence, +125 Mana → **+9% Spell Power, +6% Spell Critical Chance, +12% Casting Speed, +10 Intelligence** | 188 → 190 | the full caster weapon |
| `I505` Wailing Censer (45, orb, creep `n5C5` `n5C6`, quest) | +9% Heal Power, +10 Intelligence, +150 Mana → **+9% Heal Power, +6% Spell Critical Chance, +20% Spell Critical Damage, +8 Intelligence** | 190 → 188 | healer orb built on big crit heals |
| `I506` Shroudstep Boots (45, boots, craft) | +10 Movement Speed, +10 Intelligence, +150 Mana → **+10 Movement Speed, +10 Intelligence, +3 Mana Regeneration** | 200 → 185 | caster boots: regeneration over pool |
| `I530` Mourner's Shroud (45, cloak, shop `n5Q0`) | +12 Strength, +350 Health, +2 Armor → **+10 Strength, +300 Health, +2 Armor, +6% Dodge** | 183 → 190 | tank cloak with Dodge |
| `I531` Gravewatch Signet (45, ring, shop `n5Q0`) | +6 All Stats, +200 Mana, +150 Health → **+8 All Stats, +150 Health, +4% Critical Chance, +4% Spell Critical Chance** | 185 → 181 | the hybrid ring: both crit chances for Paladin and Fallen |

Unchanged: `I03Y` Frostrage, Axe of Balar (+40 Damage, +15 Strength, +5% Attack Speed, Frostbite, 230).

### Band 50 (budget 210, window 190-230)

| Item | Old → new | VP | Intent |
|---|---|---|---|
| `I510` Bulwark Tower Shield (50, shield, creep `n5C7`, craft) | +7 Armor, +250 Health, +7 Strength → **+7 Armor, +7 Strength, +150 Health, +6% Parry** | 208 → 208 | Parry paid with Health, Armor kept |
| `I512` Bulwark Girdle (50, belt, Grif gear, quest) | +15 Strength, +350 Health, +3 Armor → **+15 Strength, +250 Health, +3 Armor, +4% Parry** | 210 → 200 | third Parry source of the tank set |
| `I513` Mourning Cowl (50, head, creep `n5C6`, craft) | +14 Intelligence, +250 Mana, +5% Spell Power → **+12 Intelligence, +5% Spell Power, +3 Mana Regeneration, +200 Health** | 206 → 203 | the mana pool becomes regeneration and survival |
| `I515` Mourning Sigil (50, neck, Grif gear, craft) | +8% Spell Power, +5% Heal Power, +2 Mana Regeneration, +10 Intelligence → **+7% Spell Power, +5% Heal Power, +6% Spell Critical Chance, +30% Spell Critical Damage** | 200 → 201 | the strongest spell-crit neck, for damage and heals |
| `I516` Ghoulhide Jerkin (50, chest, creep `n5C4`, craft) | +15 Agility, +250 Health, +7% Attack Speed → **+20 Agility, +300 Health, +7% Dodge** | 205 → 205 | light armor dodges (Attack Speed was off-slot on a chest) |
| `I517` Ghoulfang Grips (50, gloves, Grif gear, craft) | +12 Agility, +9% Attack Speed, +20 Damage → **+12 Agility, +9% Attack Speed, +7% Critical Chance** | 198 → 194 | fang gloves crit (Damage was off-slot on gloves) |
| `I518` Ghoulhide Boots (50, boots, Grif gear, quest) | +10 Movement Speed, +15 Agility, +150 Health → **+10 Movement Speed, +15 Agility, +7% Dodge** | 205 → 195 | Ghoulhide = the evasive AGI set |
| `I532` Ashen Gauntlets (50, gloves, shop `n5Q0`) | +18 Strength, +12% Attack Speed → **+15 Strength, +10% Attack Speed, +6% Critical Chance** | 192 → 208 | STR fighter's gloves (the Grips are the AGI pair) |

Unchanged: `I511` Bulwark Plate (+6 Armor, +300 Health, +5 Health Regeneration, 205), `I514` Mourning Robe (+15
Intelligence, +200 Health, +9% Heal Power, 210).

**Set bonus changes** (a tier is 50 % of the budget: 105 VP, window 95-115):

| Set | Tier | Old → new | VP | Why |
|---|---|---|---|---|
| Ghoulhide | 2 | +20 Damage, +12 Agility → **+20 Damage, +25% Critical Damage** | 108 → 110 | the set's crit line (Grips' crit chance + this); Herald and Sniper read it at once |
| Gravewatch Bulwark | 3 | +12 Strength, +6 Health Regeneration, +100 Health → **+12 Strength, +6 Health Regeneration, +5% Parry** | 108 → 103 | the full Bulwark is the Parry tank: 15 % from shield, girdle and the tier |

Unchanged: Ghoulhide 3 (+6% Attack Speed, +10 Agility), Bulwark 2 (+3 Armor, +200 Health), Mourning Weave (2: +5% Spell
Power, +5% Heal Power; 3: +15 Intelligence, +3 Mana Regeneration). Every other set bonus stays: their lines are already
clear and the Bandit Camps tiers are pinned by `tests/quest_rewards_test.py`.

### Band 55 (Grif's uniques: 250, two-hand 450, window ±10 %)

| Item | Old → new | VP | Intent |
|---|---|---|---|
| `I520` Heartwood of Grif (55, orb, unique) | +10% Heal Power, +15 Intelligence, +250 Health → **+10% Heal Power, +15 Intelligence, +7% Spell Critical Chance, +100 Health** | 235 → 232 | crit heals feed Living Sap (25 % of the healed amount); effect unchanged |
| `I522` Rootrender, Grif's Splinter (55, two-hand, unique) | +80 Damage, +25 Strength, +10% Attack Speed → **+80 Damage, +20 Strength, +7% Critical Chance, +30% Critical Damage** | 440 → 436 | the Berserk's end piece; Splinter unchanged |

Unchanged: `I521` Ring of the Withered Grove (+10 All Stats, +300 Health, +8 Health Regeneration, Barkskin, 230).
Band 55 has no regular items yet (the item plan lists 6 non-set items at 55): see open question 2.

### Below level 25 (old stats only, VP kept)

| Item | Old → new | VP | Intent |
|---|---|---|---|
| `I009` Wooden Shield (5, shield, shop `n00B` `n00U`) | +50 Health, +5 Armor → **+3 Armor, +100 Health, +2 Health Regeneration** | 90 → 85 | "HP + armor" stick; also brings Armor to the level-5 cap of 3 |
| `I00C` Stolen Ring (5, ring, creep `n002`, Vulfern gear) | +50 Health, +1 Health Regeneration → **+3 Agility, +50 Health, +1 Health Regeneration** | 20 → 32 | a thief's ring; now inside the level-5 budget (27-33) |
| `I00G` Iron Sword (5, one-hand, shop `n00B` `n00Q`, creep `n002`) | +3 Strength, +3 Agility → **+5 Damage, +2 Strength, +2 Agility** | 24 → 31 | a sword that deals damage, for STR and AGI starters |
| `I02B` Warlord's Breastplate (20, chest, craft) | +4 Armor, +100 Health → **+3 Armor, +100 Health, +3 Health Regeneration** | 90 → 90 | the owner's exact example; differs from the set's helm and shield (Armor, STR, HP) |

The other 38 items below 25 are unchanged (they carry three stats or a combination that is not a resource stick).

### Counts

| Band | Reviewed | Changed | Unchanged |
|---|---|---|---|
| < 25 | 42 | 4 | 38 |
| 25 | 7 | 6 | 1 |
| 30 | 9 | 8 | 1 |
| 35 (35-39) | 11 | 9 | 2 |
| 40 (40-44) | 11 | 8 | 3 |
| 45 | 10 | 9 | 1 |
| 50 | 10 | 8 | 2 |
| 55 | 3 | 2 | 1 |
| Total | 103 | 54 | 49 |

Set bonuses: 2 tiers changed (Ghoulhide 2, Gravewatch Bulwark 3). The three level-125 "Magia" artifacts are not equipment
in the rule sense and stay out.

### What each archetype collects per band (items of that band)

| Band | Physical | Caster | Healer | Tank | Hybrid |
|---|---|---|---|---|---|
| 25 | Bladestorm (CC 3), Executioner (CC 3, CD 20) | Starweave (SCC 3, CS 10) | Dawnlight (Heal 4, SCC 3) | Ironclad (Parry 4), Windstrider (Dodge 4) | Ironclad + Executioner |
| 30 | Dirk (CC 4, CD 20), Gloves (CC 3), Softsteps (Dodge 5) | Prayer Orb (SCC 4), Beads (SCC 4, SCD 20) | Prayer Orb (Heal 3, SCC 4), Vestments (MP/s), set Heal 7 | Roadwarden (Parry 9) | Roadwarden + Dirk |
| 35 | Cleaver (CC 4, CD 15), Maul (CC 5) | Spire (SCC 5, SCD 20), Seal (SCC 5), Hood (MP/s 3) | Wintersong (Heal 8, SCC 4) | Rimeguard (Parry 5), Mantle / Hoarfrost (Dodge 5 / 4), Sabre (Parry 10) | Cospar's Sabre |
| 40 | Rimehide (CC 6), Longbow (CC 6), Arrows (CD 15) | Hushwand (CS 10), Pendant (SCC 5, SCD 20) | Pendant, Shroud (MP/s), Askara 3 (Heal 4) | Frostbound (Parry 10) | Collar (AGI, Armor) |
| 45 | Deadeye (CC 6, CD 25), Signet (CC 4) | Rotwood (SCC 6, CS 12), Signet (SCC 4) | Censer (Heal 9, SCC 6, SCD 20), Shroudstep (MP/s) | Gravewarden (Parry 6), Mourner's (Dodge 6) | Ossuary / Bonecarver (CC 5 / 4, Parry 6), Signet (CC 4 + SCC 4) |
| 50 | Grips / Ashen (CC 7 / 6), Ghoulhide 2 (CD 25), Jerkin / Boots (Dodge 7 + 7) | Sigil (SCC 6, SCD 30), Cowl (SP 5) | Robe (Heal 9), Sigil (Heal 5, SCC 6, SCD 30) | Bulwark (Parry 15 with the tier) | Ashen + Bulwark |
| 55 | Rootrender (CC 7, CD 30) | nothing new | Heartwood (Heal 10, SCC 7) | Withered Grove ring | nothing new |

CC Critical Chance, CD Critical Damage, SCC / SCD Spell Critical Chance / Damage, CS Casting Speed (all %).

## 3. Totals per archetype and before / after

### 3.1 Highest reachable total of each new stat (6 slots, items of that level and below)

Slot rules of `items.lua` apply: one helmet, chest, boots, cloak, gloves, amulet, belt; two rings; two one-hand weapons,
or one one-hand plus a shield-slot item (shield, bow, orb), or one two-hander; one unique. Duplicates count (two
Glacial Spires, two Signets). Item totals only, before hero sources.

| Level | Crit Chance | Crit Damage | Spell Crit Chance | Spell Crit Damage | Casting Speed | Dodge | Parry |
|---|---|---|---|---|---|---|---|
| 25 | 6 | 20 | 9 | 0 | 20 | 4 | 4 |
| 30 | 11 | 40 | 11 | 20 | 20 | 5 | 9 |
| 35 | 11 | 40 | 14 | 60 | 20 | 10 | 20 (Sabre 10) |
| 40 | 16 | 40 | 20 | 60 | 20 | 10 | 25 |
| 45 | 24 | 45 | 26 | 60 | 24 | 11 | 26 |
| 50 / 55 | 25 | 70 | 27 | 70 | 24 | 20 | 31 |

Against the global rules: the crit multiplier is 1.5 + Critical Damage, so items alone reach x2.2 physical and x2.2 spell;
Berserk (Rage Strike rank 5: +20 % chance, +100 % damage) reaches 45 % at x3.2 at most. Dodge 20 and Parry 31 cannot be
held together in 6 slots; the best avoidance kit lands near 35 % combined (Parry 31, Dodge 6), under the 50 % cap.

### 3.2 Line totals of the best kit per archetype (new lines)

Best kit = the 6 items that maximise the archetype's index below (hill-climb over all equipment at or below the level, set
bonuses included), with the two over-budget outliers Gladiator's Belt `I014` and Sting of Amatista `I02P` left out (they
sit in every physical best kit up to 55: open question 1). Hero sources included where stated.

| Level | Berserk crit (with Rage Strike 5) | Caster SCC / SCD / CS | Healer SCC / SCD | Tank Dodge / Parry (avoid) | Paladin / Fallen |
|---|---|---|---|---|---|
| 25 | 20 % x2.5 (no item crit beats the Bandit set yet) | 3 / 0 / 10 | 3 / 0 | 0 / 0 | — |
| 30 | 24 % x2.7 | 11 / 20 / 10 | 8 / 20 | 0 / 9 (9 %) | — |
| 35 | 28 % x2.5 | 14 / 60 / 0 | 8 / 20 | 5 / 9 (14 %) | — |
| 40 | 29 % x2.65 | 20 / 60 / 0 | 14 / 20 | 5 / 15 (19 %) | CC 6, Parry 14, Dodge 5 |
| 45 | 34 % x2.5 | 25 / 40 / 12 | 20 / 40 | 6 / 16 (21 %) | CC 5, Parry 16, Dodge 6 |
| 50 | 37 % x2.9 | 23 / 30 / 24 | 22 / 70 | 6 / 21 (26 %) | Fallen CC 12, CD 25, Parry 16, Dodge 13 |
| 55 | 42 % x3.05 | 23 / 30 / 24 | 22 / 70 | 6 / 21 (26 %) | Fallen CC 14, CD 55, Parry 10, Dodge 13 |

### 3.3 Before / after at 35 and 55

Assumptions: hero attributes from the template (`heroes.md` "Hero stats") at that level, no tomes; tier 1 at 35, tier 2
at 55 except the Berserk, who stays a Berserk to keep Rage Strike. Physical index = auto-attack damage per second
against 0 armor: (base + dice + 0.5 x primary + Damage) x (1 + AGI % + Attack Speed) / cooldown x (1 + chance x
(multiplier - 1)) (Berserk base 7 + 1d4, cooldown 2.0). Caster index = expected damage of one Ice Magic rank 5 cast (235 +
2.55 x INT, Mage) or Flamestrike (140 + 1.2 x INT, Sorcerer) x (1 + Spell Power) x spell crit factor. Healer index = expected
heal of Stream of Light rank 5 (225 + 2.45 x INT) or Magic of Light (110 + 1.25 x INT) x (1 + Heal Power) x spell crit
factor. Tank index = effective health against a mix of 50 % auto attacks, 25 % physical skills, 25 % magic: HP / (0.5 x
(1 - armor reduction)(1 - avoid) + 0.25 x (1 - armor reduction) + 0.25), base armor 4 plus Steel Armor 5 + 0.04 STR
(Knight) or Bulwark 5 + 0.05 STR and +8 % HP (Defender). Paladin index = tank index x (attack index / bare + Holy Shock
(95 + 0.8 STR) x power x spell crit / bare). Unique specials and skill rotations are not modelled. Each side uses its
own best kit.

| Class | Level | Before | After | Change | Line after |
|---|---|---|---|---|---|
| Berserk (Rage Strike 5) | 35 | 161 DPS | 170 DPS | +6 % | crit 28 % x2.5 (Maul, Highwayman's Gloves) |
| Berserk, with `I014` / `I02P` allowed | 35 | 214 | 229 | +7 % | 31 % x2.8 (two Frostfang Cleavers) |
| Berserk (Rage Strike 5) | 55 | 324 DPS | 372 DPS | **+15 %** | **crit 42 % x3.05** (Rootrender, Ghoulhide 3, two Signets) |
| Berserk, with `I014` / `I02P` allowed | 55 | 395 | 423 | +7 % | 34 % x3.05 |
| Herald (Lethal Precision 4) | 55 | 454 | 466 | +2 % | 46 % x2.7 |
| Mage | 35 | 653 | 695 | +6 % | SCC 14, x2.1 (two Glacial Spires) |
| Sorcerer | 55 | 534 | 595 | +11 % | SCC 23 x1.8, Casting Speed 24 % |
| Enchantress | 35 | 614 | 634 | +3 % | SCC 8 x1.7 |
| Prophet | 55 | 476 | 520 | +9 % | SCC 22 x2.2 |
| Knight | 35 | 5527 EHP | 5335 EHP | -3.5 % | Dodge 5, Parry 9; HP 2671 → 2516; vs auto attacks alone +4 % |
| Defender | 55 | 10857 EHP | 10524 EHP | -3 % | Parry 21, Dodge 6 (avoid 26 %); HP 4937 → 4418; vs auto attacks alone 18088 → 21764 (+20 %) |
| Paladin | 55 | 36886 | 33818 | -8 % | CC 13, Parry 10, Dodge 6 |
| Fallen | 55 | 1.25 M | 1.12 M | -10 % | CC 14, CD 55, Parry 10, Dodge 13 |

Not in this table (added later, 2026-12-08): Steel Armor gives +1..5 % Parry and Bulwark +5..8 %, Regeneration of Magic
+3..15 % Casting Speed, and Arcane Aura's per-ally bonus moved from Spell Power to Spell Critical Chance (`heroes.md`).

**The Berserk.** Rage Strike's +100 % Critical Damage makes every item crit point count double for him: at 55 he crits
42 % of his swings for x3.05, a crit lands as three normal hits, and his auto-attack damage rises 15 % (the largest gain of
any class). Over a fight that is in line with the caster (+11 %) and healer (+9 %) gains; the burst per swing is what to
watch in the playtest.

### 3.4 Flags

Too strong, and what was changed to tame it:
1. **Berserk crit stacking** (+15 % at 55, x3.05 crits). Brakes already in the lines: two-handers keep the one-item
   limits instead of 1.8 x; the Glacierbreaker Maul carries no Critical Damage; the Ossuary Greataxe went to the hybrid
   line (the first draft gave it +25 % Critical Damage and +6 % Attack Speed, a second Berserk axe);
   Rootrender stops at 30 % of its 37 % Critical Damage limit. Fallback if the playtest says too much: Rage Strike
   `critDamage` 0.20 per rank (x2.3 at rank 5) instead of 0.25.
2. **Tank effective health against auto attacks** +20 % at 55 (avoid 26 %, Sabre 10 % of it). Against the mixed model
   tanks lose 3 % and against magic 10 % (Health paid the Parry). First draft paid Parry with Armor too and lost 12 % against
   physical skills; the 40-50 shields, helm and girdle keep their full Armor now. Not too strong; the price 5 looks right.
3. **Dual casting weapons**: two one-hand Glacial Spires stack to 10 % / 40 % spell crit (the Mage's best kit at 35). The
   slot rule allows two one-hand weapons; kept, since two Askara's Hushwands already stacked before.
4. **Healer at 45** +15 % (Censer + Pendant + Seal: 20 % spell crit x1.9). Fine against the old jump from 40 to 45; watch.

Too weak:
5. **Hybrids** lose 8-10 % on their combined index at 55 (and 3-10 % at 40-50): their old picks were raw Strength, Damage,
   Health pieces that now carry lines they half use (the Damage on Ghoulfang Grips was off-slot; the Health on Ghoulhide
   Boots became Dodge). Their dedicated pieces are the Ossuary Greataxe, Bonecarver and Gravewatch Signet; the Paladin's
   heals and Holy Shock crit through Spell Critical Chance, which the index counts only for Holy Shock. Open question 2.
6. **Casting Speed** tops out at 24 % (two weapons): no caster gloves exist at 25-55. Open question 3.
7. **Low-level outliers** stay best-in-slot up to 55: Gladiator's Belt `I014` (195 VP at level 15, budget 70), Sting of
   Amatista `I02P` (105, hidden -75 HP `A046`), Heart of Wolfern `I02A` (75 at level 5), Special Ring `I00L` (140 at 10,
   5 Armor over the cap 4, hidden -2 INT `A00O`), Apprentice Shirt `I00B` and Scout's Staff `I02G` (140 at 10 / 15),
   Unusual Orb `I000` (120 at 10). Open question 1. Also a hidden -5 % Attack Speed `A01U` on Simple Axe `I006`.

## 4. For the implementer

### 4.1 Which stat goes where

- **Engine stats** (Damage, attributes, Armor, Health, Mana, Health / Mana Regeneration, Attack Speed, Movement Speed) stay
  item bonus abilities in `iabi`. Abilities are shared between items: change an item's `iabi` list, never an ability's
  value. A new Damage ability would also go into `attackBonusAbilities` (`core/stats.lua`; none is needed here); a new
  regeneration or attack speed ability goes into `StatPanel.LIFE_REGEN` / `MANA_REGEN` / `ATTACK_SPEED`
  (`systems/stat_panel.lua`, kept equal to `war3map.w3a` by `tests/stat_panel_abilities_test.py`).
- **Scripted stats** (Spell Power, Heal Power and the seven new ones) are one `Stats.define` row per item in
  `src/systems/item_stats.lua`, values as fractions. Set tiers use `stats = {[n] = {...}}` in `item_sets.lua`.

New `iabi` per changed item (existing abilities; `NEW-*` see below):

| Item | New `iabi` | `item_stats.lua` row |
|---|---|---|
| I009 | A00Z, A05P, A581 | — |
| I00C | A00B, A00K, A02L | — |
| I00G | A01V, NEW-SA2 | — |
| I02B | A00Z, A05P, A05L | — |
| I02Z | A06I, A05P | parry 0.04 |
| I030 | A05K, A060 | critChance 0.03 |
| I031 | A077 | spellPower 0.06, spellCritChance 0.03, castingSpeed 0.10 |
| I032 | A069, A00G | healPower 0.04, spellCritChance 0.03 |
| I034 | A078, A06D | dodge 0.04 |
| I042 | A06K, A00E | critChance 0.03, critDamage 0.20 |
| I588 | A06I, A00J | parry 0.05 |
| I590 | A05S, A00J, A066 | parry 0.04 |
| I589 | A05K | critChance 0.04, critDamage 0.20 |
| I58C | A06D, A02I, A05P | critChance 0.03 |
| I592 | A078, A06F | dodge 0.05 |
| I58A | A05I | spellPower 0.03, healPower 0.03, spellCritChance 0.04 |
| I58B | A05O, A00L, A069, A05P | — |
| I591 | A00G | spellPower 0.05, spellCritChance 0.04, spellCritDamage 0.20 |
| I039 | A06I, A05S, A05P | parry 0.05 |
| I03A | A05V | critChance 0.04, critDamage 0.15 |
| I03B | A00G | spellPower 0.07, spellCritChance 0.05, spellCritDamage 0.20 |
| I03C | A069, A00G | healPower 0.08, spellCritChance 0.04 |
| I03D | A05R, A05P | dodge 0.04 |
| I03F | A067, NEW-MR3, A063 | — |
| I03G | A5I1, A064 | dodge 0.05 |
| I043 | A079, A05X | critChance 0.05 |
| I03W | A067, A00M | spellPower 0.08, spellCritChance 0.05 |
| I03H | A5I1, A06G | critChance 0.06 |
| I03N | A062, A00E, A05P | parry 0.06 |
| I03P | A5I1, A064, A066 | parry 0.04 |
| I03Q | A5I6, A064, A069 | — |
| I03R | A069, A05O | spellPower 0.09, castingSpeed 0.10 |
| I03S | A05I | spellPower 0.06, spellCritChance 0.05, spellCritDamage 0.20 |
| I03T | A05V, A06D | critChance 0.06 |
| I03U | A06C, A06E | critDamage 0.15 |
| I500 | A062, A5I1, A05P | parry 0.06 |
| I501 | A5I9, A5I3 | critChance 0.05, parry 0.06 |
| I502 | A05V, A05S | critChance 0.04, parry 0.06 |
| I503 | A05V | critChance 0.06, critDamage 0.25 |
| I504 | A05I | spellPower 0.09, spellCritChance 0.06, castingSpeed 0.12 |
| I505 | A05O | healPower 0.09, spellCritChance 0.06, spellCritDamage 0.20 |
| I506 | A05R, A05I, NEW-MR3 | — |
| I530 | A5I1, A02X, A066 | dodge 0.06 |
| I531 | A05Y, A00J | critChance 0.04, spellCritChance 0.04 |
| I510 | A010, A5I0, A00J | parry 0.06 |
| I512 | A05X, A064, A00Z | parry 0.04 |
| I513 | A067, NEW-MR3, A063 | spellPower 0.05 |
| I515 | (none: every stat is scripted) | spellPower 0.07, healPower 0.05, spellCritChance 0.06, spellCritDamage 0.30 |
| I516 | NEW-AG20, A02X | dodge 0.07 |
| I517 | A06F, A5IC | critChance 0.07 |
| I518 | A05R, A02Y | dodge 0.07 |
| I532 | A05X, A061 | critChance 0.06 |
| I520 | A5I6, A05P | healPower 0.10, spellCritChance 0.07 |
| I522 | A5IA, A5I3 | critChance 0.07, critDamage 0.30 |

Values of the abilities used: A00B AGI 3, A00E STR 5, A00G INT 5, A00J HP 150, A00K HP 50, A00L Mana 100, A00M Mana 50,
A00Z Armor 3, A010 Armor 7, A01V Damage 5, A02I AS 5 %, A02L HP/s 1, A02X HP 300, A02Y AGI 15, A05I INT 10, A05K Damage 20,
A05L HP/s 3 (unused today, already in `LIFE_REGEN`), A05O INT 8, A05P HP 100, A05R MS 10, A05S STR 8, A05V Damage 30,
A05X STR 15, A05Y All Stats 8, A060 AS 3 %, A061 AS 10 %, A062 Armor 6, A063 HP 200 (stock default), A064 HP 250, A066
Armor 2, A067 INT 12, A069 MP/s 2, A06C Damage 25, A06D AGI 8, A06E AS 6 %, A06F AGI 12, A06G AS 8 %, A06I Armor 4, A06K
Damage 40, A077 MP/s 1, A078 MS 5, A079 Damage 55, A581 HP/s 2, A5I0 STR 7, A5I1 STR 10, A5I3 STR 20, A5I6 INT
15, A5I9 Damage 60, A5IA Damage 80, A5IC AS 9 %.

New abilities (3; ops `tools/objops/feat-item-refactor_w3a.json`, `like` an existing one, name `!!Strength` style):
- `NEW-SA2`: `AIx4` with Istr 2, Iagi 2, Iint 0 (like `A00B`) for the Iron Sword.
- `NEW-AG20`: `AIx4` with Iagi 20 (like `A02Y`) for the Ghoulhide Jerkin.
- `NEW-MR3`: `AIrm` with Imrp 3 (like `A069`) for Frostweave Hood, Shroudstep Boots, Mourning Cowl; add it to
  `StatPanel.MANA_REGEN`. Do not reuse `A5IM` (Mourning Weave's tier ability: an item copy of a set ability blocks the tier,
  `game_systems.md` "Item sets").

Abilities no item uses afterwards: A068, A06A, A06B, A06H, A580, A5I2, A5I4, A5I7, A5ID, A5IE. Leave them in the map
(deleting changes `StatPanel.ATTACK_SPEED` and its test for nothing).

`src/systems/item_stats.lua` after the change (sorted; unchanged rows I000, I00B, I00H, I02G, I02M, I514, I597 kept):

```lua
Stats.define("I000", {spellPower = 0.10})
Stats.define("I00B", {healPower = 0.10})
Stats.define("I00H", {spellPower = 0.05, healPower = 0.05})
Stats.define("I02G", {healPower = 0.10})
Stats.define("I02M", {spellPower = 0.02})
Stats.define("I02Z", {parry = 0.04})
Stats.define("I030", {critChance = 0.03})
Stats.define("I031", {spellPower = 0.06, spellCritChance = 0.03, castingSpeed = 0.10})
Stats.define("I032", {healPower = 0.04, spellCritChance = 0.03})
Stats.define("I034", {dodge = 0.04})
Stats.define("I039", {parry = 0.05})
Stats.define("I03A", {critChance = 0.04, critDamage = 0.15})
Stats.define("I03B", {spellPower = 0.07, spellCritChance = 0.05, spellCritDamage = 0.20})
Stats.define("I03C", {healPower = 0.08, spellCritChance = 0.04})
Stats.define("I03D", {dodge = 0.04})
Stats.define("I03G", {dodge = 0.05})
Stats.define("I03H", {critChance = 0.06})
Stats.define("I03N", {parry = 0.06})
Stats.define("I03P", {parry = 0.04})
Stats.define("I03R", {spellPower = 0.09, castingSpeed = 0.10})
Stats.define("I03S", {spellPower = 0.06, spellCritChance = 0.05, spellCritDamage = 0.20})
Stats.define("I03T", {critChance = 0.06})
Stats.define("I03U", {critDamage = 0.15})
Stats.define("I03W", {spellPower = 0.08, spellCritChance = 0.05})
Stats.define("I042", {critChance = 0.03, critDamage = 0.20})
Stats.define("I043", {critChance = 0.05})
Stats.define("I500", {parry = 0.06})
Stats.define("I501", {critChance = 0.05, parry = 0.06})
Stats.define("I502", {critChance = 0.04, parry = 0.06})
Stats.define("I503", {critChance = 0.06, critDamage = 0.25})
Stats.define("I504", {spellPower = 0.09, spellCritChance = 0.06, castingSpeed = 0.12})
Stats.define("I505", {healPower = 0.09, spellCritChance = 0.06, spellCritDamage = 0.20})
Stats.define("I510", {parry = 0.06})
Stats.define("I512", {parry = 0.04})
Stats.define("I513", {spellPower = 0.05})
Stats.define("I514", {healPower = 0.09})
Stats.define("I515", {spellPower = 0.07, healPower = 0.05, spellCritChance = 0.06, spellCritDamage = 0.30})
Stats.define("I516", {dodge = 0.07})
Stats.define("I517", {critChance = 0.07})
Stats.define("I518", {dodge = 0.07})
Stats.define("I520", {healPower = 0.10, spellCritChance = 0.07})
Stats.define("I522", {critChance = 0.07, critDamage = 0.30})
Stats.define("I530", {dodge = 0.06})
Stats.define("I531", {critChance = 0.04, spellCritChance = 0.04})
Stats.define("I532", {critChance = 0.06})
Stats.define("I588", {parry = 0.05})
Stats.define("I589", {critChance = 0.04, critDamage = 0.20})
Stats.define("I58A", {spellPower = 0.03, healPower = 0.03, spellCritChance = 0.04})
Stats.define("I58C", {critChance = 0.03})
Stats.define("I590", {parry = 0.04})
Stats.define("I591", {spellPower = 0.05, spellCritChance = 0.04, spellCritDamage = 0.20})
Stats.define("I592", {dodge = 0.05})
Stats.define("I597", {parry = 0.10})
```

`src/systems/item_sets.lua`:
- Ghoulhide: `tiers = {[2] = {"A5IN"}, [3] = {"A5IP", "A5IQ"}}, stats = {[2] = {critDamage = 0.25}}` (`A5IO` unused).
- Gravewatch Bulwark: `tiers = {[2] = {"A5IG", "A5IH"}, [3] = {"A5II", "A5IJ"}}, stats = {[3] = {parry = 0.05}}` (`A5IK` unused).
- Buff texts (`fube`, w3h): B5I6 / B5I7 / B5I8 and B5I0 / B5I1 / B5I2 to the new tier lines in the existing format, e.g.
  `|cFFFFCC002 items:|r |cff00f000+20|r Damage, |cff00f000+25%|r Critical Damage`.

### 4.2 Tooltip lines

One line per stat in the order of the stat line above, same as today: `|cff00f000+<n>|r <Name>` for points,
`|cff00f000+<n>%|r <Name>` for percents; `ides` and `utub` equal; set pieces keep the closing `|cff999999Set: <name>|r`,
uniques the `Unique` line and the effect line (`[Parry] 10% chance to avoid an attack.` on the Sabre stays an effect line).
Names, exactly as the stat panel labels them:

| Stat | Tooltip line |
|---|---|
| critChance | `|cff00f000+6%|r Critical Chance` |
| critDamage | `|cff00f000+25%|r Critical Damage` |
| spellCritChance | `|cff00f000+5%|r Spell Critical Chance` |
| spellCritDamage | `|cff00f000+20%|r Spell Critical Damage` |
| castingSpeed | `|cff00f000+10%|r Casting Speed` |
| dodge | `|cff00f000+7%|r Dodge` |
| parry | `|cff00f000+6%|r Parry` |

### 4.3 Tools, tests, vault

- `tools/item_style.py`: add the seven names to `GLOSSARY` (no aliases needed; the longest-first term list keeps
  "Spell Critical Damage" ahead of "Critical Damage" ahead of "Damage"); add one price table (`PRICES`: the existing ones
  plus `Critical Chance` 8, `Critical Damage` 2, `Spell Critical Chance` 6, `Spell Critical Damage` 1.5, `Casting Speed` 2,
  `Dodge` 5, `Parry` 5 per 1 %), `limit(stat, level)` (the floors above), the slot table of section 1 and a `stats` lint
  that, for every equipment tooltip at level 25+, checks: 2-4 stat lines, at most two new stats, no new stat below 25,
  slot allowed, under the limit (uniques exempt from the limit only for their effect line), Armor cap, VP window; and that
  every `%` line has a matching `item_stats.lua` value. `tools/vault_items.py` `VP_COST` should import that table (today
  it has none of the new names, so the vault would show `vp` empty for 50 items).
- `ai_docs/style.md`: seven glossary rows (`tests/item_rules_test.py` `test_glossary_doc_lists_every_name`).
- `tests/item_rules_test.py`: glossary cases for the new names; a test that runs the new `stats` lint.
- `tests/deadly_way_items_test.py` and `tests/quest_rewards_test.py`: they price every `item_stats.lua` value at
  `1000 x fraction` (10 VP per %); price by stat name instead (critChance 800, critDamage 200, spellCritChance 600,
  spellCritDamage 150, castingSpeed 200, dodge 500, parry 500, spell / heal power 1000). Every new line passes their
  ±10 % windows (Deadly Way count stays 22).
- `tests/cospar_sabre_test.py`: nothing (the Sabre does not change).
- `tests/item_sets_test.lua`, `tests/stats_test.lua`, `tests/combat_stats_test.lua`: no production numbers of these items
  are pinned; run them.
- Autotests that pin item stats and need their tables updated: `autotest/tests/fv_items.lua` (25-45 Frozen Valley items),
  `deadly_way_items.lua` (45-55 items, Ghoulhide and Bulwark tiers), `bandit_sets.lua` and `bandit_quests.lua` (level 30
  pieces). Add one in-game check that a tooltip percent equals `Stats.get` on pickup for a new-stat item per kind (for
  example I03A, I504, I518, I510). `hero_stats_tier2_swap` keeps using I03E (unchanged).
- Vault: `python3 tools/vault_export.py` regenerates the 54 item notes and the two set notes; one line in
  `Restoria ORPG/6 Changelog.md`; in `Система VP.md` the example "20 % на 25 ур." should read 22 (a hand-written text,
  so as a suggestion).
- Work order: ops for w3a (3 new abilities) → w3t (`iabi`, `ides`, `utub` of 54 items) → w3h (6 buff texts) →
  `item_stats.lua`, `item_sets.lua`, `stat_panel.lua` → `item_style.py` / `vault_items.py` / tests → `python3 tools/build.py`,
  `python3 tools/test.py`, `objedit diffgit . HEAD` → autotests `fv_items`, `deadly_way_items`, `bandit_sets`,
  `bandit_quests`, `combat_stats`, `stat_panel`.

## 5. Open questions for the owner

1. **Low-level items far over budget stay best-in-slot to level 55** (Gladiator's Belt 195 VP at 15, Sting of Amatista,
   Heart of Wolfern, Special Ring, Apprentice Shirt, Scout's Staff, Unusual Orb; three hide a negative ability).
   Recommendation: a separate pass that brings levels 5-15 to the VP window, starting with Gladiator's Belt and Sting of
   Amatista, which sit in every physical best kit.
2. **Hybrids (Paladin, Fallen) lose 8-10 % at 55**; level 55 has only Grif's uniques. Recommendation: the planned six
   level-55 items include a hybrid pair (a ring with Critical Chance + Spell Critical Chance + Armor, a one-hand STR weapon
   with Parry), a caster weapon and a physical neck.
3. **No caster gloves at 25-55**, so Casting Speed stops at 24 % (two weapons). Recommendation: keep the price 2 and add
   caster gloves (Intelligence, Casting Speed, Mana Regeneration) to the next item batch, rather than turning a physical
   glove into one.
4. **Berserk at 55 crits 42 % of swings for x3.05** (+15 % auto-attack damage, the largest gain). Recommendation: ship as
   designed and playtest; if bursts kill bosses' adds too fast, Rage Strike `critDamage` 0.20 per rank instead of 0.25.
5. **Tanks trade 6-10 % Health for 20-26 % avoidance**: +20 % against auto attacks, -3 % against a mixed fight, -10 %
   against magic. Recommendation: keep (Parry 5 VP is fair), and let a boss that hits with skills stay dangerous; if tanks
   feel brittle on Grif, give the 55 batch a tank neck with Health and Armor only.

## 6. As built (2026-12-08)

Objects: `tools/objops/feat-item-refactor_w3a.json` (the three new abilities: `NEW-SA2` is `A3R0`, `NEW-AG20` is `A3R1`,
`NEW-MR3` is `A3R2`, names `!!Strength, Agility`, `!!Agility`, `!Mp/s`), `_w3t.json` (`iabi`, `ides`, `utub` of the 54 items,
nothing else; names do not carry stats), `_w3h.json` (`fube` of B5I0-B5I2 and B5I6-B5I8). `item_stats.lua` is the block of 4.1
as written. `objedit diffgit` against the design commit: w3a +A3R0 +A3R1 +A3R2, w3t 162 entries (54 items x 3 fields), w3h
6 `fube`, every other object file byte-identical. Iron Sword's `utub` was a `TRIGSTR` reference and is now a literal like
every other changed text.

Decisions the design left open:
- The `stats` lint is part of `python3 tools/item_style.py lint` (no separate command). It reads the slot from `icla` /
  `ilev`, the weapon kind from the stat line (Damage = physical, Spell or Heal Power = magic, a shield-slot caster item = orb,
  the `Right hand` slot line = arrows, not melee) and the armor line from the attributes (Agility without Strength = light;
  Strength or Armor = heavy).
- The budget window is ± 10 % or ± 20 VP, whichever is smaller, everywhere, also for Grif's uniques (section 2 says ± 10 % for
  band 55; all three pass the stricter window). Unique budgets: 6 x level - 42 below level 50, level + 5 from 50 on.
- A unique's effect line (`[Parry] 10% chance ...`) counts as one of its new stats for the "at most two" rule, is not priced
  (the Sabre stays 168 VP) and may exceed the limit; on any other item it may not.
- `tests/deadly_way_items_test.lua` reads the Deadly Way items from their creation ops; it now lays
  `feat-item-refactor_w3t.json` over them, and an item without any bonus ability (Mourning Sigil, `iabi` empty) still counts in
  `tests/deadly_way_items_test.py` (22 items).
- Autotests: the item tables of `fv_items`, `deadly_way_items`, `bandit_sets`, `bandit_quests` follow the new lines and also
  check the seven combat stats through `Stats.get` and that the removed bonus abilities are gone; `item_sets` (Warlord armor
  3 + 3 + 3 with the new Breastplate). New `autotest/tests/item_refactor.lua`: every changed item's abilities, `Stats` values
  and tooltip percents on a hero, the new abilities through the natives (A3R2 against a measured mana rate), the stat panel
  rows of a six-item kit, a save / load round trip with three changed items, and the capture `item_refactor_tooltip`.
- Not done here (the worktree has no vault notes): `tools/vault_export.py`, the changelog line and the `Система VP.md`
  suggestion (section 4.3); run them in the main checkout after the merge.
- Game-lane selection: `--only ir_items_abilities_stats_tooltips,ir_new_bonus_abilities,ir_stat_panel_rows,ir_save_load_round_trip,item_refactor_tooltip,fv_items_level_and_stats,fv_sets_tiers,dw_items_level_and_stats,dw_sets_tiers,bs_pieces_level_and_stats,bs_set_roadwarden,bs_set_exile,bs_set_highwayman,bs_cospar_sabre_stats,bc_reward_items_level_and_stats,sets_huntress_and_warlord,stats_pet_not_counted,stat_panel_rows_match_natives,stat_panel_measured_rates`;
  capture `item_refactor_tooltip` (Glacial Spire in slot 0, hovered).
