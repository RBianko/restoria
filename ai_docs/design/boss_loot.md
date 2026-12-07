# Boss loot: slot tables for the ten bosses

Design, 2026-12-07. Nothing here is implemented yet. It replaces the per-row chances and the minimum-3 rule in `src/systems/drops.lua` (`BOSSES`, `Drops.rollBoss`, `Drops.atLeast`) with slot groups. The proposal the owner saw first is the vault note `1 Обзор/Ресерч дроп боссов.md`. The numbers come from a scratch simulation (20 000 kills per case), and the formulas are in section 4.

Fixed by the owner:

- A slot gives 1 item of its list at 1-3 players and 2 different items at 4-7 players. A boss has a gear slot, a recipe slot and a book slot. Groups roll independently.
- Balance the drops by level. Add items where a boss has none: recipes, level-up books and expensive resources.
- Finished craft results (set pieces) drop finished only from bosses; creeps drop the recipe.
- Quest and chain trophies do not change.
- Cospar's three set recipes need Cospar's Seal.

## Owner decisions, 2026-12-07 (they override the text below where it differs)

- Questions 1-3 of section 6: accepted as designed (Noaru 1 gear piece per kill with the level 15 set pieces on Amatista; Cospar gives the Seal, a set recipe and a finished level 30 piece every kill; a profession book every early kill, Berserk in the slot).
- Question 4, the owner's words: "давай скейлить коины и ресурсы к игрокам (но к тем кто убивал босса, а не просто в игре (то же правило и для предметов)". Everything scales with the PARTICIPANTS of the kill, not with the players in the game:
  - a participant is a player whose units dealt damage to the boss or its fight-owned adds, or healed inside the fight, during the fight that ended in the kill (the rows of the boss damage meter); at least 1;
  - slot size: 1 item at 1-3 participants, 2 different items at 4-7;
  - every `always` count and every material stack in the tables is the number for 3 participants; at `p` participants it is `max(1, floor(count * p / 3 + 0.5))`. This replaces the "x1 / 2" counts of the boss materials and the fixed coins.
- Question 5: Cospar's Gilded Sabre (gap G1) is the next items task; G2 and G3 wait for a playtest.

## 1. Scheme

| Group | Rule | Used for |
|---|---|---|
| `always` | every entry drops, `count` copies; a count may be `{a, b}`: `a` at 1-3 players, `b` at 4-7 | coins (count rises with level), the boss's own material, the zone material |
| `gear` slot | 1 item at 1-3 players, 2 different items at 4-7, picked by weight | boss-named items, finished set pieces, band items |
| `recipes` slot | same | recipe scrolls of the band |
| `books` slot | same | profession books (bosses 1-3), skill books `I02Y`-`I038`, tier-2 books `I2B1`-`I2B3`, Ultimate Tome |
| chance group | one roll against `chance`; a hit drops 1 item by weight (the creep group rule) | `materials` (expensive refined resources), `unique` (the boss uniques) |
| `trophies` | `always`, entries gated by `when` | chain trophies (appended by the `Chain.STEPS` loop), Taro's key |

- **Weights.** Inside a slot the per-kill chance at 1-3 players is weight / sum of the group's weights. Most slots sum to 100, so the weight is the percent. At 4-7 players the slot draws twice without replacement: the second item is drawn from the rest by the same weights, so a heavy entry is almost certain and a light one roughly doubles.
- **Minimum-3 rule goes away.** A kill is never empty because `always` and the three slots never miss. At 1-3 players the lowest is 5 kinds. `Drops.BOSS_MINIMUM`, `Drops.atLeast` and today's `Drops.rollBoss` are removed.
- **Item levels.** No entry needs a hero level above the boss's own level (the level is the item's hit points, checked on pickup). The one exception is Askara (37), who drops her own level 40 set, as she does today.
- **Counts** come from the levels: early bosses get 2-3 coins and one stack of the zone resource; late bosses get 4-6 coins, 3-6 zone materials and their boss material. The boss material (not Grif's Heartwood) doubles at 4-7 players, because the recipe slot then also gives 2 recipes.
- **Expensive resources** are a `materials` chance group of 50-80 %. It holds the refined resources the boss's own recipes need, for example Steel, Cloth and Leather at Cospar, and Hardened Steel, Improved Wood and Quality Leather in Frozen Valley.

## 2. Tables per boss

Columns:

- **Lvl**: the item level (hit points), shown for gear and skill books.
- **Weight or count**: the weight in slots and chance groups, `xN` in `always` (`x1 / 2` = 1 at 1-3 players, 2 at 4-7).
- **At 1-3 players**: the per-kill chance at the balance point (for chance groups, group chance x weight share).
- **Change**: compared to today's row. "**new**" means the entry is not on this boss today; "(on X today)" names the boss it moves from or shares with.

### Vulfern

Level 5, Wolf Forest (1-6); gates Deep Forest (6-10). Profession books start here (profession at hero level 10).

| Group | Item | Lvl | Weight or count | At 1-3 players | Change |
|---|---|---|---|---|---|
| always | `I029` Gold Coin |  | x2 | always | today 70 % + 50 % |
| always | `I01F` Animal Skin |  | x3 | always | today 85 % |
| gear slot | `I02A` Heart of Wolfern | 5 | 15 | 15 % | today 15 % |
| gear slot | `I00K` Warrior's Helmet | 5 | 30 | 30 % | today 55 % |
| gear slot | `I02U` Sage Ring | 5 | 25 | 25 % | today 45 % |
| gear slot | `I00A` Lost Ring | 5 | 15 | 15 % | **new** |
| gear slot | `I00C` Stolen Ring | 5 | 15 | 15 % | **new** |
| recipes slot | `I01B` [Recipe] Leather |  | 40 | 40 % | **new** |
| recipes slot | `I01Z` [Recipe] Cloth |  | 40 | 40 % | **new** |
| recipes slot | `I01M` [Recipe] Robber's Boots |  | 20 | 20 % | **new** (on Bernaoz, Taro today) |
| books slot | `I001` Book: Berserk |  | 50 | 50 % | today 100 % |
| books slot | `I002` Book: Shaman |  | 25 | 25 % | **new** |
| books slot | `I00Y` Book: Cursed |  | 25 | 25 % | today 2 % |
| materials 50 % | `I01H` Torn Cloth x2 |  | 1 | 16.7 % | today 85 % |
| materials 50 % | `I020` Reinforcement Stone |  | 1 | 16.7 % | today 35 % |
| materials 50 % | `I01J` Leather |  | 1 | 16.7 % | today 35 % |
| trophies | `I02L` Wolfern Trophy | | x1 | while its quest is idle | unchanged |

### Bernaoz

Level 10, Deep Forest (6-10); gates Poisonous Lands (10-15).

| Group | Item | Lvl | Weight or count | At 1-3 players | Change |
|---|---|---|---|---|---|
| always | `I029` Gold Coin |  | x3 | always | today 100 % + 50 % + 50 % + 50 % |
| always | `I01J` Leather |  | x1 | always | today 85 % |
| gear slot | `I012` Paw of Bernaoz | 10 | 20 | 20 % | today 25 % |
| gear slot | `I00B` Apprentice Shirt | 10 | 25 | 25 % | today 45 % |
| gear slot | `I00L` Special Ring | 10 | 20 | 20 % | today 45 % |
| gear slot | `I00J` Leather Cape | 10 | 20 | 20 % | **new** |
| gear slot | `I01L` Robber's Boots | 10 | 15 | 15 % | **new** |
| recipes slot | `I01M` [Recipe] Robber's Boots |  | 50 | 50 % | today 65 % |
| recipes slot | `I01N` [Recipe] Gloves of Clarity |  | 30 | 30 % | **new** (on Taro today) |
| recipes slot | `I022` [Recipe] Warlord's Helmet |  | 20 | 20 % | **new** (on Amatista today) |
| books slot | `I00S` Book: Druid |  | 25 | 25 % | today 50 % |
| books slot | `I004` Book: Knight |  | 25 | 25 % | today 50 % |
| books slot | `I00W` Book: Bard |  | 25 | 25 % | today 50 % |
| books slot | `I00X` Book: Combat Druid |  | 25 | 25 % | **new** |
| materials 60 % | `I01K` Steel x2 |  | 1 | 20 % | today 35 % |
| materials 60 % | `I020` Reinforcement Stone x2 |  | 1 | 20 % | today 65 % |
| materials 60 % | `I01I` Cloth |  | 1 | 20 % | **new** |
| trophies | `I02K` Bernaoz Trophy | | x1 | while its quest is idle | unchanged |

### Taro

Level 12, Deep Forest edge at the East Gate; gates Poisonous Lands (10-15).

| Group | Item | Lvl | Weight or count | At 1-3 players | Change |
|---|---|---|---|---|---|
| always | `I029` Gold Coin |  | x3 | always | today 50 % + 75 % + 50 % + 50 % + 25 % |
| always | `I01I` Cloth |  | x1 | always | today 75 % |
| gear slot | `I02C` Forest Hunter's Axe | 10 | 25 | 25 % | today 30 % |
| gear slot | `I01P` Huntress Arrows | 10 | 25 | 25 % | today 40 % |
| gear slot | `I01O` Gloves of Clarity | 10 | 20 | 20 % | **new** |
| gear slot | `I000` Unusual Orb | 10 | 15 | 15 % | **new** |
| gear slot | `I02G` Scout's Staff | 10 | 15 | 15 % | **new** (on Amatista today) |
| recipes slot | `I01N` [Recipe] Gloves of Clarity |  | 50 | 50 % | today 35 % |
| recipes slot | `I01M` [Recipe] Robber's Boots |  | 30 | 30 % | today 35 % |
| recipes slot | `I025` [Recipe] Huntress's Quiver |  | 20 | 20 % | **new** (on Amatista today) |
| books slot | `I00U` Book: Archer |  | 25 | 25 % | today 50 % |
| books slot | `I00V` Book: Mage |  | 25 | 25 % | today 50 % |
| books slot | `I003` Book: Warlock |  | 25 | 25 % | today 50 % |
| books slot | `I00Z` Book: Enchantress |  | 25 | 25 % | **new** |
| materials 60 % | `I01J` Leather x2 |  | 1 | 20 % | today 75 % |
| materials 60 % | `I020` Reinforcement Stone x2 |  | 1 | 20 % | today 47 % |
| materials 60 % | `I01K` Steel |  | 1 | 20 % | **new** |
| trophies | `I019` Key to the East Gate | | x1 | always | unchanged (today 100 %) |

### Amatista

Level 20, Poisonous Lands instance; gates Magic Grove (15-25). Takes the level 15 piece of each of the four Magic Grove sets.

| Group | Item | Lvl | Weight or count | At 1-3 players | Change |
|---|---|---|---|---|---|
| always | `I029` Gold Coin |  | x3 | always | **new** |
| always | `I020` Reinforcement Stone |  | x4 | always | today 45 % + 25 % |
| gear slot | `I02P` Sting of Amatista | 15 | 15 | 15 % | today 20 % |
| gear slot | `I02I` Sword of the Wise Knight | 15 | 25 | 25 % | today 35 % |
| gear slot | `I01E` Warlord's Helmet | 15 | 15 | 15 % | **new** (on Noaru today) |
| gear slot | `I024` Huntress's Quiver | 15 | 15 | 15 % | **new** (on Noaru today) |
| gear slot | `I026` Bandit's Gloves | 15 | 15 | 15 % | **new** (on Noaru today) |
| gear slot | `I02N` Sage's Sandals | 15 | 15 | 15 % | **new** |
| recipes slot | `I025` [Recipe] Huntress's Quiver |  | 25 | 25 % | today 25 % |
| recipes slot | `I02Q` [Recipe] Bandit's Gloves |  | 25 | 25 % | today 25 % |
| recipes slot | `I022` [Recipe] Warlord's Helmet |  | 25 | 25 % | today 25 % |
| recipes slot | `I02R` [Recipe] Sage's Sandals |  | 25 | 25 % | today 25 % |
| books slot | `I02Y` Level 2 Spellbook | 15 | 40 | 40 % | **new** |
| books slot | `I035` Level 3 Spellbook | 20 | 60 | 60 % | **new** |
| materials 80 % | `I01J` Leather x3 |  | 1 | 26.7 % | **new** |
| materials 80 % | `I01I` Cloth x2 |  | 1 | 26.7 % | **new** |
| materials 80 % | `I01K` Steel x2 |  | 1 | 26.7 % | **new** |
| trophies | `I02J` Amatista Trophy | | x1 | while its quest is idle | unchanged |

Leaves this boss: `I02G` Scout's Staff (today 35 %), `I02H` Robust Leather Boots (today 35 %).

### Noaru

Level 27, Magic Grove instance (15-25); gates Bandit Camps (25-35). Keeps four level 20 set pieces (Bandit's Helmet and Axe, Cloak of the Sage, Sage's Ring) and both named items. Adds the two level 25 items that have no source today. Huntress's Battle Bow leaves; its recipe `I01T` is in his recipe slot.

| Group | Item | Lvl | Weight or count | At 1-3 players | Change |
|---|---|---|---|---|---|
| always | `I029` Gold Coin |  | x3 | always | **new** |
| always | `I020` Reinforcement Stone |  | x3 | always | **new** |
| gear slot | `I007` Cloak of Noaru | 20 | 12 | 12 % | today 25 % |
| gear slot | `I013` Amulet of Noaru | 15 | 12 | 12 % | today 20 % |
| gear slot | `I027` Bandit's Helmet | 20 | 12 | 12 % | today 25 % |
| gear slot | `I028` Bandit's Axe | 20 | 12 | 12 % | today 25 % |
| gear slot | `I02M` Cloak of the Sage | 20 | 12 | 12 % | today 25 % |
| gear slot | `I02O` Sage's Ring of Wisdom | 20 | 12 | 12 % | today 25 % |
| gear slot | `I02Z` Ironclad Bastion | 25 | 14 | 14 % | **new** |
| gear slot | `I030` Bladestorm Edge | 25 | 14 | 14 % | **new** |
| recipes slot | `I02S` [Recipe] Warlord's Breastplate |  | 20 | 20 % | **new** |
| recipes slot | `I02X` [Recipe] Bandit's Axe |  | 20 | 20 % | **new** |
| recipes slot | `I02W` [Recipe] Bandit's Helmet |  | 20 | 20 % | **new** |
| recipes slot | `I02T` [Recipe] Sage's Ring of Wisdom |  | 20 | 20 % | **new** |
| recipes slot | `I01T` [Recipe] Huntress's Battle Bow |  | 20 | 20 % | **new** |
| books slot | `I02Y` Level 2 Spellbook | 15 | 20 | 20 % | **new** |
| books slot | `I035` Level 3 Spellbook | 20 | 40 | 40 % | **new** |
| books slot | `I037` Level 4 Spellbook | 25 | 40 | 40 % | **new** |
| materials 75 % | `I023` Sharpening Stone x3 |  | 1 | 25 % | **new** |
| materials 75 % | `I01K` Steel x3 |  | 1 | 25 % | **new** |
| materials 75 % | `I01V` Treated Wood x3 |  | 1 | 25 % | **new** |
| trophies | `I580` Noaru Trophy | | x1 | while its chain step is idle | unchanged |

Leaves this boss: `I01E` Warlord's Helmet (today 25 %), `I01Q` Huntress's Battle Bow (today 25 %), `I024` Huntress's Quiver (today 25 %), `I026` Bandit's Gloves (today 25 %).

### Cospar

Level 35, Bandit Camps (25-35); gates Frozen Valley. The three set recipes need Cospar's Seal (one per craft).

| Group | Item | Lvl | Weight or count | At 1-3 players | Change |
|---|---|---|---|---|---|
| always | `I029` Gold Coin |  | x4 | always | **new** |
| always | `I596` Cospar's Seal |  | x1 / 2 | always | today 50 % |
| gear slot | `I588` Roadwarden Bulwark | 30 | 1 | 16.7 % | **new** |
| gear slot | `I589` Highwayman's Dirk | 30 | 1 | 16.7 % | **new** |
| gear slot | `I58A` Exile's Prayer Orb | 30 | 1 | 16.7 % | **new** |
| gear slot | `I58B` Exile's Vestments | 30 | 1 | 16.7 % | **new** |
| gear slot | `I58C` Highwayman's Gloves | 30 | 1 | 16.7 % | **new** |
| gear slot | `I58D` Roadwarden Hauberk | 30 | 1 | 16.7 % | **new** |
| recipes slot | `I593` [Recipe] Roadwarden Helm |  | 1 | 33.3 % | today 15 % |
| recipes slot | `I594` [Recipe] Exile's Prayer Beads |  | 1 | 33.3 % | today 15 % |
| recipes slot | `I595` [Recipe] Highwayman's Softsteps |  | 1 | 33.3 % | today 15 % |
| books slot | `I035` Level 3 Spellbook | 20 | 20 | 20 % | **new** |
| books slot | `I037` Level 4 Spellbook | 25 | 40 | 40 % | **new** |
| books slot | `I038` Level 5 Spellbook | 30 | 40 | 40 % | **new** |
| materials 60 % | `I01K` Steel x4 |  | 1 | 20 % | **new** |
| materials 60 % | `I01I` Cloth x3 |  | 1 | 20 % | **new** |
| materials 60 % | `I01J` Leather x4 |  | 1 | 20 % | **new** |
| trophies | `I581` Cospar Trophy | | x1 | while its chain step is idle | unchanged |

### Askara

Level 37, Frozen Valley (35-45). Caster boss: Askara's set, caster level 35 items.

| Group | Item | Lvl | Weight or count | At 1-3 players | Change |
|---|---|---|---|---|---|
| always | `I029` Gold Coin |  | x4 | always | today 100 % + 50 % |
| always | `I03J` Askara's Silent Veil |  | x1 / 2 | always | today 100 % |
| always | `I03I` Frost Shard |  | x3 | always | today 100 % + 100 % + 100 % |
| gear slot | `I03Q` Askara's Shroud | 40 | 30 | 30 % | today 25 % |
| gear slot | `I03R` Askara's Hushwand | 40 | 20 | 20 % | **new** |
| gear slot | `I03S` Askara's Pendant | 40 | 20 | 20 % | **new** |
| gear slot | `I03B` Glacial Spire | 35 | 15 | 15 % | **new** |
| gear slot | `I03C` Wintersong Orb | 35 | 15 | 15 % | **new** |
| recipes slot | `I561` [Recipe] Askara's Hushwand |  | 40 | 40 % | **new** |
| recipes slot | `I03Z` [Recipe] Askara's Pendant |  | 30 | 30 % | **new** |
| recipes slot | `I044` [Recipe] Glacial Spire |  | 30 | 30 % | **new** |
| books slot | `I037` Level 4 Spellbook | 25 | 50 | 50 % | **new** |
| books slot | `I038` Level 5 Spellbook | 30 | 50 | 50 % | **new** |
| materials 60 % | `I01Y` Hardened Steel x2 |  | 1 | 20 % | **new** |
| materials 60 % | `I01W` Improved Wood x2 |  | 1 | 20 % | **new** |
| materials 60 % | `I01X` Quality Leather x2 |  | 1 | 20 % | **new** |
| unique 12 % | `I03W` Seal of the Demoness | 37 | 1 | 12 % | today 12 % |
| trophies | `I582` Askara Trophy | | x1 | while its chain step is idle | unchanged |

### Cronk

Level 41, Frozen Valley (35-45). Agility boss: Packleader's set, Hoarfrost Treads, one melee weapon.

| Group | Item | Lvl | Weight or count | At 1-3 players | Change |
|---|---|---|---|---|---|
| always | `I029` Gold Coin |  | x4 | always | today 100 % + 50 % |
| always | `I03K` Cronk's Fang |  | x2 / 4 | always | today 100 % + 50 % |
| always | `I03I` Frost Shard |  | x4 | always | today 100 % + 100 % + 100 % |
| gear slot | `I03T` Packleader's Longbow | 40 | 30 | 30 % | today 25 % |
| gear slot | `I03U` Packleader's Arrows | 40 | 20 | 20 % | **new** |
| gear slot | `I03V` Packleader's Grips | 40 | 20 | 20 % | **new** |
| gear slot | `I03D` Hoarfrost Treads | 35 | 15 | 15 % | **new** |
| gear slot | `I03A` Frostfang Cleaver | 35 | 15 | 15 % | **new** |
| recipes slot | `I562` [Recipe] Packleader's Arrows |  | 40 | 40 % | **new** |
| recipes slot | `I040` [Recipe] Packleader's Grips |  | 30 | 30 % | **new** |
| recipes slot | `I045` [Recipe] Hoarfrost Treads |  | 30 | 30 % | **new** |
| books slot | `I037` Level 4 Spellbook | 25 | 25 | 25 % | **new** |
| books slot | `I038` Level 5 Spellbook | 30 | 75 | 75 % | **new** |
| materials 60 % | `I01X` Quality Leather x2 |  | 2 | 30 % | **new** |
| materials 60 % | `I01W` Improved Wood x2 |  | 1 | 15 % | **new** |
| materials 60 % | `I01Y` Hardened Steel x2 |  | 1 | 15 % | **new** |
| unique 12 % | `I03X` Collar of the Hound | 41 | 1 | 12 % | today 12 % |
| trophies | `I583` Cronk Trophy | | x1 | while its chain step is idle | unchanged |

### Balar

Level 45, Frozen Valley (35-45); gates The Deadly Way (45-55). Strength boss: Frostbound set, Signet, Rimeguard Helm.

| Group | Item | Lvl | Weight or count | At 1-3 players | Change |
|---|---|---|---|---|---|
| always | `I029` Gold Coin |  | x5 | always | today 100 % + 50 % |
| always | `I03L` Balar's Frozen Heart |  | x1 / 2 | always | today 100 % |
| always | `I03I` Frost Shard |  | x5 | always | today 100 % + 100 % + 100 % |
| gear slot | `I03P` Frostbound Girdle | 40 | 30 | 30 % | today 25 % |
| gear slot | `I03N` Frostbound Aegis | 40 | 20 | 20 % | **new** |
| gear slot | `I03O` Frostbound Cuirass | 40 | 20 | 20 % | **new** |
| gear slot | `I03E` Signet of the Frozen Heart | 35 | 15 | 15 % | **new** |
| gear slot | `I039` Rimeguard Helm | 35 | 15 | 15 % | **new** |
| recipes slot | `I560` [Recipe] Frostbound Aegis |  | 40 | 40 % | **new** |
| recipes slot | `I041` [Recipe] Frostbound Cuirass |  | 30 | 30 % | **new** |
| recipes slot | `I03M` [Recipe] Signet of the Frozen Heart |  | 30 | 30 % | **new** |
| books slot | `I038` Level 5 Spellbook | 30 | 40 | 40 % | **new** |
| books slot | `I2B1` Tier-2 Spellbook I | 45 | 60 | 60 % | **new** |
| materials 60 % | `I01Y` Hardened Steel x3 |  | 2 | 30 % | **new** |
| materials 60 % | `I01W` Improved Wood x2 |  | 1 | 15 % | **new** |
| materials 60 % | `I01X` Quality Leather x2 |  | 1 | 15 % | **new** |
| unique 10 % | `I03Y` Frostrage, Axe of Balar | 45 | 1 | 10 % | today 10 % |
| trophies | `I584` Balar Trophy | | x1 | while its chain step is idle | unchanged |

### Grif

Level 55, The Deadly Way (45-55). The three boss-only set pieces lead; the three recipe pieces drop finished as the rarer half.

| Group | Item | Lvl | Weight or count | At 1-3 players | Change |
|---|---|---|---|---|---|
| always | `I029` Gold Coin |  | x6 | always | today 100 % + 100 % + 50 % |
| always | `I543` Rotted Heartwood |  | x2 | always | today 100 % + 100 % |
| always | `I540` Grave Dust |  | x6 | always | today 100 % + 100 % + 100 % + 100 % + 100 % |
| gear slot | `I512` Bulwark Girdle | 50 | 25 | 25 % | today 20 % |
| gear slot | `I514` Mourning Robe | 50 | 25 | 25 % | today 20 % |
| gear slot | `I518` Ghoulhide Boots | 50 | 25 | 25 % | today 20 % |
| gear slot | `I511` Bulwark Plate | 50 | 9 | 9 % | **new** |
| gear slot | `I515` Mourning Sigil | 50 | 8 | 8 % | **new** |
| gear slot | `I517` Ghoulfang Grips | 50 | 8 | 8 % | **new** |
| recipes slot | `I563` [Recipe] Bulwark Tower Shield |  | 2 | 22.2 % | **new** |
| recipes slot | `I564` [Recipe] Mourning Cowl |  | 2 | 22.2 % | **new** |
| recipes slot | `I565` [Recipe] Ghoulhide Jerkin |  | 2 | 22.2 % | **new** |
| recipes slot | `I550` [Recipe] Bulwark Plate |  | 1 | 11.1 % | **new** |
| recipes slot | `I551` [Recipe] Mourning Sigil |  | 1 | 11.1 % | **new** |
| recipes slot | `I552` [Recipe] Ghoulfang Grips |  | 1 | 11.1 % | **new** |
| books slot | `I2B1` Tier-2 Spellbook I | 45 | 30 | 30 % | **new** |
| books slot | `I2B2` Tier-2 Spellbook II | 50 | 30 | 30 % | **new** |
| books slot | `I2B3` Tier-2 Spellbook III | 55 | 20 | 20 % | **new** |
| books slot | `I2U1` Ultimate Tome | 45 | 20 | 20 % | today 25 % |
| materials 60 % | `I541` Ghoul Claw x4 |  | 1 | 20 % | **new** |
| materials 60 % | `I542` Ectoplasm x4 |  | 1 | 20 % | **new** |
| materials 60 % | `I01Y` Hardened Steel x4 |  | 1 | 20 % | **new** |
| unique 28 % | `I520` Heartwood of Grif | 55 | 10 | 10 % | today 10 % |
| unique 28 % | `I521` Ring of the Withered Grove | 55 | 10 | 10 % | today 10 % |
| unique 28 % | `I522` Rootrender, Grif's Splinter | 55 | 8 | 8 % | today 8 % |

Data notes:

- Every item that leaves a boss keeps a source:
  - `I02G`: creep `n00D` and now Taro.
  - `I02H`: creep `n00C`.
  - `I01Q`: craft with `I01T`, plus creep `n003` at 0.1 %.
  - `I01E`, `I024`, `I026`: Amatista.

- Three item names disagree with their level: `I013` Amulet of Noaru says "(20th level)" but has level 15, `I02G` Scout's Staff says "(15th level)" but has level 10, and `I00F` Rookie Gloves says "(5th level)" but has level 1. The tables use the level (hit points).
- `I02F` [Recipe] Poison Arrows has no `RECIPES` row, so it is left out of every slot.

## 3. Gaps (new items needed)

The tables above work today without these items.

| # | Where | Missing | Spec | Effect when added |
|---|---|---|---|---|
| G1 | Cospar, `unique` 12 % | a boss unique below level 37 | **Cospar's Gilded Sabre** (vault draft, `3 Предметы/Предметы/Cospar's Gilded Sabre.md`): level 35, Weapons, Unique, +30 Attack, +12 Strength, +3 % attack speed, [Parry] 10 % evasion (stock Evasion, no Lua); unique budget 6 x 35 - 42 = 168 VP (151-185); 4000 gold like the Frozen Valley uniques; add it to `UNIQUE_ITEMS` | Cospar 5991 → 6473 gold per kill, gear 1.12 per kill like Askara; closes most of the Cospar → Askara step (section 4) |
| G2 | Noaru `recipes` slot | a recipe whose result is level 25-30 (none exist; the slot uses level 20 recipes under Noaru's level 27) | one recipe for a level 25 piece in a slot no level 25 item covers, e.g. **[Recipe] Arcane Singer's Mantle**: Spine, level 25, Intelligence/Mana caster, 110 VP ± 10 %; needs Reinforcement Stone 2, Cloth 4, Sharpening Stone 2; scroll 1000 gold; Noaru-only | Noaru's recipe slot gets one entry at its own band (weight 20) |
| G3 | Amatista and Noaru, `unique` ~10 % | a true rare (the uniques start at Askara) | optional boss uniques per the VP rule 6 x level - 42: Amatista level 20 (78 VP, e.g. a poison-proc Neck), Noaru level 27 (120 VP, e.g. a spell-power Neck with a mana proc) | gear per kill 1.0 → 1.1 on the two instance bosses |

No other band lacks items. Every boss has 5-8 gear entries and a recipe slot and a book slot made of existing items.

## 4. Balance check

How the numbers are computed:

- The script simulates 20 000 kills per case; 3 and 5 players are the two slot sizes.
- **Kinds** count distinct item types and include coins. Trophies and Taro's key are left out: add 1 while a quest is idle.
- **Value** is the gold value of a kill:
  - Items and recipe scrolls: `igol`.
  - Equipment with no price: 70 x item level, the price line of the level 25-50 items.
  - Profession books: **500**. This is an assumption: the Pedestal `n00M` sells them at the stock price, which is not in the repo.
  - `I02Y`: 500, as in `skill_books.lua`.
  - Unpriced zone materials (Torn Cloth, Frost Shard, Ghoul Claw, Ectoplasm): 60, like Animal Skin and Grave Dust.
  - Boss materials (Seal, Veil, Fang, Heart, Heartwood): 500.
  - Gold Coin: 12.5 + 2 x boss level, the pickup formula with the picker at the boss level.
  - Keys and trophies: 0.
- **Kills to see all gear** is the expected number of kills at 3 players until every gear-slot entry has dropped once. The party shares one drop, so this is also the number for one player.
- **Today** is today's rows with the minimum-3 rule.

| Boss | Lvl | Kinds 3p min-max (mean) | Gear 3p | Value 3p | Value / level | Kinds 5p | Gear 5p | Value 5p | Kills to see all gear 3p | Today 3p: kinds / gear / value |
|---|---|---|---|---|---|---|---|---|---|---|
| Vulfern | 5 | 5-6 (5.5) | 1.00 | 1234 | 247 | 8-9 (8.5) | 2.00 | 2189 | 13 | 5.4 / 1.15 / 1153 |
| Bernaoz | 10 | 5-6 (5.6) | 1.00 | 2043 | 204 | 8-9 (8.6) | 2.00 | 3539 | 12 | 6.1 / 1.13 / 2181 |
| Taro | 12 | 5-6 (5.6) | 1.00 | 2079 | 173 | 8-9 (8.6) | 2.00 | 3568 | 12 | 5.8 / 0.70 / 2009 |
| Amatista | 20 | 5-6 (5.8) | 1.00 | 2654 | 133 | 8-9 (8.8) | 2.00 | 4286 | 16 | 3.4 / 1.49 / 1495 |
| Noaru | 27 | 5-6 (5.7) | 1.00 | 3963 | 147 | 8-9 (8.7) | 2.00 | 6984 | 22 | 3.3 / 3.30 / 2801 |
| Cospar | 35 | 5-6 (5.6) | 1.00 | 5991 | 171 | 8-9 (8.6) | 2.00 | 11019 | 15 | 3.0 / 0.00 / 3132 |
| Askara | 37 | 6-8 (6.7) | 1.12 | 7362 | 199 | 9-11 (9.7) | 2.12 | 13352 | 13 | 3.4 / 0.37 / 2048 |
| Cronk | 41 | 6-8 (6.7) | 1.12 | 8012 | 195 | 9-11 (9.7) | 2.12 | 14441 | 13 | 3.4 / 0.37 / 2309 |
| Balar | 45 | 6-8 (6.7) | 1.10 | 8684 | 193 | 9-11 (9.7) | 2.10 | 15459 | 13 | 3.4 / 0.35 / 1991 |
| Grif | 55 | 6-8 (6.9) | 1.28 | 12644 | 230 | 9-11 (9.9) | 2.28 | 21444 | 23 | 4.1 / 0.88 / 5604 |

Reading:

- **Value rises with every boss.** Early bosses stay close to today (-6 % to +7 %). Amatista, Noaru and Cospar gain x1.4 to x1.9, and the Frozen Valley bosses and Grif x2.3 to x4.4, because today they drop almost no gear.
- **Kinds per kill** go from 5.5 to 6.9 at 3 players and are never below 5. At 5 players they are 8.5 to 9.9 (at most 11), because the three slots double.
- **No gear list comes out whole in two kills** at 3 or 5 players (0 % in the simulation for every boss).

Places where the first draft broke the curve, and the fix:

1. **Vulfern at 5 players.** With three gear entries, the whole list came out in two kills 49 % of the time. Fix: added the two Wolf Forest rings `I00A` and `I00C`.
2. **4-entry gear slots** (Bernaoz, Taro, Cronk, Balar) gave the whole list in two kills 16 % of the time at 5 players. Fix: a 5th entry on each (`I01L`, `I02G`, `I03A`, `I039`).
3. **Noaru.** Today's 10 items plus the two level 25 items made 12 entries and about 35 kills to see them all. Fix: the four level 15 set pieces moved to Amatista, the right level for them. Noaru now has 8 entries and about 22 kills.
4. **Amatista dip.** The first draft (2187) was worth less than Bernaoz (2339). Fixes:
   - The level 15 pieces from Noaru.
   - Level 3 Spellbook at 60 % of the book slot.
   - Reinforcement Stone x4 in `always`.
   - Materials at 80 %.
   - Early `always` resources cut to one stack (Leather x2 and Cloth x2 had made Bernaoz and Taro too rich).

   Amatista is now 2654 but still the lowest per level (133), because the level 15-20 items cost 225-820 gold while level 10 shop items cost 725. At 70 gold per item level it would be 3108 (155 per level). The cause is the old prices, not the loot.
5. **Cospar → Askara step** (+1371 gold over 2 levels). Askara is in a new zone and has a unique row; Cospar has no unique. Fixes:
   - Askara's Frost Shards go 3 / 4 / 5 for Askara / Cronk / Balar, and Askara's books are 50/50.
   - G1 (Cospar's Gilded Sabre) brings Cospar to 6473 and the step to about +890.

## 5. Rules for the implementer

### Data shape (on top of the creep `groups` format)

```lua
{boss = "askara", groups = {
	{name = "always", always = true, items = {{"I029", count = 4}, {"I03J", count = {1, 2}}, {"I03I", count = 3}}},
	{name = "gear", slot = true, items = {{"I03Q", 30}, {"I03R", 20}, {"I03S", 20}, {"I03B", 15}, {"I03C", 15}}},
	{name = "recipes", slot = true, items = {{"I561", 40}, {"I03Z", 30}, {"I044", 30}}},
	{name = "books", slot = true, items = {{"I037", 50}, {"I038", 50}}},
	{name = "materials", chance = 60, items = {{"I01Y", 1, count = 2}, {"I01W", 1, count = 2}, {"I01X", 1, count = 2}}},
	{name = "unique", chance = 12, items = {"I03W"}},
}},
```

- **Group kind.** A group carries exactly one of `always = true`, `slot = true` or `chance = n`. Creep groups keep `chance` only, so `always` and `slot` are rejected there.
- **Entries:**
  - In `always`: `"I029"` (count 1) or `{"I029", count = n}`; a weight is rejected.
  - In slot and chance groups: `"I03W"` (weight 1) or `{"I03Q", weight, count = n}`.
  - Any table entry may carry `when`; `{make = ..., weight = n}` stays valid.
- **`count`** is a positive integer, or `{a, b}` with `1 <= a <= b`: `a` at 1-3 players, `b` at 4-7. It must not exceed the item's stack limit (`ItemStackConfig`: `I020` 5, others 25).
- **Slot size:** `Drops.slotSize(n)` = 1 for n <= 3 and 2 otherwise. The player count at death time is `Difficulty.current()` (the same count that scales boss HP).
- **Trophies.** The `Chain.STEPS` loop appends `{step.trophy, when = function() return Chain.trophyDrops(step.id) end}` to the row's `trophies` group and creates `{name = "trophies", always = true, items = {}}` when the row has none. Taro's key `I019` sits in Taro's `trophies` group.
- The full `BOSSES` table is in the appendix, ready to paste.

### Roll (pure, `Drops.rollBoss(groups, players, random)`)

Groups are rolled in table order, and the result is a list of `{entry = compiled entry, count = n}`.

1. **`always`:** every open entry (`when` nil or true), no roll.
2. **Slot:**
   1. The pool is the open entries.
   2. Draw `min(slotSize, #pool)` times with `Drops.pickWeighted(pool, random())`, removing each pick from the pool (one `random()` per pick).
   3. A pool with no open entry drops nothing.
3. **Chance group:** exactly `Drops.rollGroups`: one `random()` against `chance`, one for the pick, and it is skipped when no entry is open.

`random() = 0` makes every chance group hit and every slot take its first entries in order. `random() = 100` makes every chance group below 100 miss and every slot take its last entries. The autotests use these two values.

### Spawn and announce

- `Drops.spawn` takes `{entry, count}` hits (a bare entry still means count 1, so the creep path is unchanged).
- When the created item has charges (resources, `iuse` 1), it is one item with `SetItemCharges(item, count)`. Otherwise `count` items are made (Gold Coin, keys).
- The announce prints one line per hit: the item name, plus ` x<count>` when the count is above 1.

### Validation (`Drops.compile`, at load)

- A boss row has `boss` and `groups`. An old `items` row is rejected.
- Group names are unique within a row, and every group has at least one entry.
- Slot groups:
  - At least 2 entries; a single entry belongs in `always`.
  - No rawcode twice in one slot, because 2 different items are promised.
  - Weights above 0.
- A boss row has at least one `always` or slot group with an ungated entry, so a kill is never empty.
- `Drops.verify` walks the boss groups as it walks the creep groups (item exists, maker registered, boss defined).

### Tests and tools that read `BOSSES` or `Drops.bosses`

| File | Today | Change |
|---|---|---|
| `tests/drops_test.lua` | `#Drops.bosses == 10`; `bossRow(id).entries`; the minimum-3 block (`BOSS_MINIMUM`, `atLeast`, `rollBoss`, the Cospar 20 000-kill check); `onDeath` expects 12 / 11 Vulfern items, 17 Grif items and the Cospar miss case | Pin the ten rows with a `describe()` table like the creep `TABLE`. Replace the minimum-3 block with slot tests: 1 item at 3 players and 2 distinct at 4; count `{1, 2}`; `when` inside a slot; weight frequencies with a seeded random; a slot pool smaller than the size; never empty. Recount `onDeath` with `random = 0`: Vulfern gives `I029` x2, `I01F` x3, `I02A`, `I01B`, `I001`, `I01H` x2 and `I02L` while its quest is idle |
| `autotest/tests/bosses.lua` | `expectedLoot(id)` takes every entry (all rolls hit at 0); `boss_drops_at_least_three` expects Cospar `I594, I595, I596` at random 100 | `expectedLoot` becomes the codes of `Drops.rollBoss(row.groups, Difficulty.current(), function() return 0 end)`. Replace the test with `boss_drops_slots`: Cospar at random 100 and 1-3 players gives `I029`, `I596`, `I58D`, `I595`, `I038` (+ `I581` while idle) |
| `autotest/tests/bandit_sets.lua` `bs_cospar_drop_row` | checks entries 1-4 = `I593`-`I596` at 15/15/15/50, entry 5 = `I581` | check the `always` group has `I596` count `{1, 2}`, `recipes` is a slot of `I593`-`I595`, and `trophies` holds `I581` |
| `autotest/tests/deadly_way_items.lua` `dw_grif_loot_row` | `#row.entries == 17`; entry 17 = Tome at 25 % | the `books` slot holds `Ultimates.TOME` with weight 20; `unique` is a 28 % group of `I520`-`I522` |
| `autotest/tests/drops.lua` `drops_make_entry` | builds entries with `Drops.compileItems` | build a one-group row with `Drops.compileGroups`; drop `compileItems` once nothing uses it |
| `autotest/tests/quest_chains.lua` `chain_trophy_drops_when_idle` | random 100, counts `I583` | unchanged: trophies sit in an `always` group gated by `when` |
| `tests/item_rules_test.py` | `BOSSES` from `item_style.drop_tables`, `len == 10`, `boss_loot` set | parse groups. Add: each boss group holds one kind (`gear` = equipment, `recipes` = `iwbr` scrolls, `books` = books, `materials` = `rat3`, `unique` = `Unique` tooltip); a gear slot has at least 3 entries; no entry above the boss's unit level (`ulev`), Askara's level 40 set excepted; finished set pieces only in boss rows |
| `tools/item_style.py` `drop_tables` | regex for `{boss = "x", items = {...}}` | parse boss groups like creep groups (`always`, `slot`, `chance`, `count`); `boss_loot` = every code in every group. Rerun `python3 -I tools/item_style.py lint` |
| `tools/vault_world.py` `drop_section` | boss rows print "каждая строка роллится отдельно" | print per group: "всегда" with the count, "слот: 1 предмет (2 при 4-7 игроках)" with the weight share, "шанс N %". Trophy conditions from `when`. Then `python3 tools/vault_export.py` |

Docs to update in the same change:

- `ai_docs/systems/game_systems.md` "Drops": boss data, the minimum rule becomes slots, and `Drops.bosses` introspection is now `groups`.
- `ai_docs/systems/bosses.md`: each boss's "Loot" line and "Loot and respawn".
- The skill books section: "Boss drops of books are planned" becomes done.
- The vault changelog line `6 Changelog.md`, because the change is player-visible.

## 6. Open questions for the owner

1. **Noaru gives 1 gear piece per kill at 3 players instead of 3.3 today** (the minimum-3 rule over ten 25 % rows). His four level 15 set pieces move to Amatista.
   - *Recommendation:* keep it. The kill is worth more (2801 → 3963 gold) through the new recipe and book slots and the two orphan level 25 items, and both named items stay his.
2. **Cospar drops the Seal and a set recipe every kill**, so every kill gives one craftable level 30 piece. His gear slot also gives one finished piece of the Roadwarden, Exile's or Highwayman's set, which today only quests give at 10-15 %.
   - *Recommendation:* keep it. The pieces are level 30 from a level 35 boss, and the value stays on the curve (5991).
   - Alternative: Seal as a 50 % chance group. This keeps the seal chase but leaves recipes without seals.
3. **Profession books:** every early kill now gives one (today Bernaoz and Taro give none in 1 kill of 8), but a specific book falls from 50 % to 25 %, and Berserk on Vulfern from 100 % to 50 %. All eleven are spread over the three bosses.
   - *Recommendation:* keep it. The Pedestal sells all eleven.
   - Alternative: Berserk back to `always` on Vulfern (+1 kind).
4. **Scaling at 4-7 players:** only the boss materials double (Seal, Veil, Fang, Heart; Heartwood stays 2); coins and zone materials stay fixed.
   - *Recommendation:* keep it. Doubling coins and shards would push 5-player kills past 11 kinds.
5. **Gaps G1-G3:** make Cospar's Gilded Sabre (G1) in the next items task.
   - *Recommendation:* G1 yes; G2 and G3 only if mid-game feels thin after a playtest.

## Appendix: `BOSSES` in the new shape

Chain trophies are appended to `trophies` by the `Chain.STEPS` loop. The rows are in boss-level order (today's file order is the same).

```lua
local BOSSES = {
	{boss = "vulfern", groups = {
		{name = "always", always = true, items = {{"I029", count = 2}, {"I01F", count = 3}}},
		{name = "gear", slot = true, items = {{"I02A", 15}, {"I00K", 30}, {"I02U", 25}, {"I00A", 15}, {"I00C", 15}}},
		{name = "recipes", slot = true, items = {{"I01B", 40}, {"I01Z", 40}, {"I01M", 20}}},
		{name = "books", slot = true, items = {{"I001", 50}, {"I002", 25}, {"I00Y", 25}}},
		{name = "materials", chance = 50, items = {{"I01H", 1, count = 2}, "I020", "I01J"}},
	}},
	{boss = "bernaoz", groups = {
		{name = "always", always = true, items = {{"I029", count = 3}, "I01J"}},
		{name = "gear", slot = true, items = {{"I012", 20}, {"I00B", 25}, {"I00L", 20}, {"I00J", 20}, {"I01L", 15}}},
		{name = "recipes", slot = true, items = {{"I01M", 50}, {"I01N", 30}, {"I022", 20}}},
		{name = "books", slot = true, items = {{"I00S", 25}, {"I004", 25}, {"I00W", 25}, {"I00X", 25}}},
		{name = "materials", chance = 60, items = {{"I01K", 1, count = 2}, {"I020", 1, count = 2}, "I01I"}},
	}},
	{boss = "taro", groups = {
		{name = "always", always = true, items = {{"I029", count = 3}, "I01I"}},
		{name = "gear", slot = true, items = {{"I02C", 25}, {"I01P", 25}, {"I01O", 20}, {"I000", 15}, {"I02G", 15}}},
		{name = "recipes", slot = true, items = {{"I01N", 50}, {"I01M", 30}, {"I025", 20}}},
		{name = "books", slot = true, items = {{"I00U", 25}, {"I00V", 25}, {"I003", 25}, {"I00Z", 25}}},
		{name = "materials", chance = 60, items = {{"I01J", 1, count = 2}, {"I020", 1, count = 2}, "I01K"}},
		{name = "trophies", always = true, items = {"I019"}},
	}},
	{boss = "amatista", groups = {
		{name = "always", always = true, items = {{"I029", count = 3}, {"I020", count = 4}}},
		{name = "gear", slot = true, items = {{"I02P", 15}, {"I02I", 25}, {"I01E", 15}, {"I024", 15}, {"I026", 15}, {"I02N", 15}}},
		{name = "recipes", slot = true, items = {{"I025", 25}, {"I02Q", 25}, {"I022", 25}, {"I02R", 25}}},
		{name = "books", slot = true, items = {{"I02Y", 40}, {"I035", 60}}},
		{name = "materials", chance = 80, items = {{"I01J", 1, count = 3}, {"I01I", 1, count = 2}, {"I01K", 1, count = 2}}},
	}},
	{boss = "noaru", groups = {
		{name = "always", always = true, items = {{"I029", count = 3}, {"I020", count = 3}}},
		{name = "gear", slot = true, items = {{"I007", 12}, {"I013", 12}, {"I027", 12}, {"I028", 12}, {"I02M", 12}, {"I02O", 12}, {"I02Z", 14}, {"I030", 14}}},
		{name = "recipes", slot = true, items = {{"I02S", 20}, {"I02X", 20}, {"I02W", 20}, {"I02T", 20}, {"I01T", 20}}},
		{name = "books", slot = true, items = {{"I02Y", 20}, {"I035", 40}, {"I037", 40}}},
		{name = "materials", chance = 75, items = {{"I023", 1, count = 3}, {"I01K", 1, count = 3}, {"I01V", 1, count = 3}}},
	}},
	{boss = "cospar", groups = {
		{name = "always", always = true, items = {{"I029", count = 4}, {"I596", count = {1, 2}}}},
		{name = "gear", slot = true, items = {"I588", "I589", "I58A", "I58B", "I58C", "I58D"}},
		{name = "recipes", slot = true, items = {"I593", "I594", "I595"}},
		{name = "books", slot = true, items = {{"I035", 20}, {"I037", 40}, {"I038", 40}}},
		{name = "materials", chance = 60, items = {{"I01K", 1, count = 4}, {"I01I", 1, count = 3}, {"I01J", 1, count = 4}}},
	}},
	{boss = "askara", groups = {
		{name = "always", always = true, items = {{"I029", count = 4}, {"I03J", count = {1, 2}}, {"I03I", count = 3}}},
		{name = "gear", slot = true, items = {{"I03Q", 30}, {"I03R", 20}, {"I03S", 20}, {"I03B", 15}, {"I03C", 15}}},
		{name = "recipes", slot = true, items = {{"I561", 40}, {"I03Z", 30}, {"I044", 30}}},
		{name = "books", slot = true, items = {{"I037", 50}, {"I038", 50}}},
		{name = "materials", chance = 60, items = {{"I01Y", 1, count = 2}, {"I01W", 1, count = 2}, {"I01X", 1, count = 2}}},
		{name = "unique", chance = 12, items = {"I03W"}},
	}},
	{boss = "cronk", groups = {
		{name = "always", always = true, items = {{"I029", count = 4}, {"I03K", count = {2, 4}}, {"I03I", count = 4}}},
		{name = "gear", slot = true, items = {{"I03T", 30}, {"I03U", 20}, {"I03V", 20}, {"I03D", 15}, {"I03A", 15}}},
		{name = "recipes", slot = true, items = {{"I562", 40}, {"I040", 30}, {"I045", 30}}},
		{name = "books", slot = true, items = {{"I037", 25}, {"I038", 75}}},
		{name = "materials", chance = 60, items = {{"I01X", 2, count = 2}, {"I01W", 1, count = 2}, {"I01Y", 1, count = 2}}},
		{name = "unique", chance = 12, items = {"I03X"}},
	}},
	{boss = "balar", groups = {
		{name = "always", always = true, items = {{"I029", count = 5}, {"I03L", count = {1, 2}}, {"I03I", count = 5}}},
		{name = "gear", slot = true, items = {{"I03P", 30}, {"I03N", 20}, {"I03O", 20}, {"I03E", 15}, {"I039", 15}}},
		{name = "recipes", slot = true, items = {{"I560", 40}, {"I041", 30}, {"I03M", 30}}},
		{name = "books", slot = true, items = {{"I038", 40}, {"I2B1", 60}}},
		{name = "materials", chance = 60, items = {{"I01Y", 2, count = 3}, {"I01W", 1, count = 2}, {"I01X", 1, count = 2}}},
		{name = "unique", chance = 10, items = {"I03Y"}},
	}},
	{boss = "grif", groups = {
		{name = "always", always = true, items = {{"I029", count = 6}, {"I543", count = 2}, {"I540", count = 6}}},
		{name = "gear", slot = true, items = {{"I512", 25}, {"I514", 25}, {"I518", 25}, {"I511", 9}, {"I515", 8}, {"I517", 8}}},
		{name = "recipes", slot = true, items = {{"I563", 2}, {"I564", 2}, {"I565", 2}, "I550", "I551", "I552"}},
		{name = "books", slot = true, items = {{"I2B1", 30}, {"I2B2", 30}, {"I2B3", 20}, {"I2U1", 20}}},
		{name = "materials", chance = 60, items = {{"I541", 1, count = 4}, {"I542", 1, count = 4}, {"I01Y", 1, count = 4}}},
		{name = "unique", chance = 28, items = {{"I520", 10}, {"I521", 10}, {"I522", 8}}},
	}},
}
```
