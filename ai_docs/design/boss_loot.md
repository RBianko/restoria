# Boss loot: slot tables for the ten bosses

Design, 2026-12-07. Built on 2026-12-07 (branch `feat/boss-loot-slots`) as reconciled here with the owner decisions; the code is `src/systems/drops.lua` (`BOSSES`, `Drops.rollBoss`) and `src/systems/boss_meter.lua` (`BossMeter.participants`), the as-built reference is `ai_docs/systems/game_systems.md` "Drops". It replaced the per-row chances and the minimum-3 rule (`Drops.atLeast`, `Drops.BOSS_MINIMUM`, both removed) with slot groups. The proposal the owner saw first is the vault note `1 Обзор/Ресерч дроп боссов.md`. The numbers come from a scratch simulation (20 000 kills per case), and the formulas are in section 4.

Fixed by the owner:

- A slot gives 1 item of its list at 1-3 participants and 2 different items at 4-7 participants (the players who took part in the kill, see below). A boss has a gear slot, a recipe slot and a book slot. Groups roll independently.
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
- Question 5: Cospar's Gilded Sabre (gap G1) is the next items task; G2 and G3 wait for a playtest. G1 is built (2026-12-07, branch `feat/cospar-sabre`, `I597`).

## 1. Scheme

| Group | Rule | Used for |
|---|---|---|
| `always` | every entry drops; `count` is the number for 3 participants, scaled to the kill's participants | coins (count rises with level), the boss's own material, the zone material |
| `gear` slot | 1 item at 1-3 participants, 2 different items at 4-7, picked by weight | boss-named items, finished set pieces, band items |
| `recipes` slot | same | recipe scrolls of the band |
| `books` slot | same | profession books (bosses 1-3), skill books `I02Y`-`I038`, tier-2 books `I2B1`-`I2B3`, Ultimate Tome |
| chance group | one roll against `chance`; a hit drops 1 item by weight (the creep group rule); `materials` stacks scale like `always` counts, `unique` never | `materials` (expensive refined resources), `unique` (the boss uniques) |
| `trophies` | `always`, entries gated by `when`, never scaled | chain trophies (appended by the `Chain.STEPS` loop), Taro's key |

- **Weights.** Inside a slot the per-kill chance at 1-3 participants is weight / sum of the group's weights. Most slots sum to 100, so the weight is the percent. At 4-7 participants the slot draws twice without replacement: the second item is drawn from the rest by the same weights, so a heavy entry is almost certain and a light one roughly doubles.
- **Minimum-3 rule goes away.** A kill is never empty because `always` and the three slots never miss. At 1-3 participants the lowest is 5 kinds. `Drops.BOSS_MINIMUM` and `Drops.atLeast` are removed; `Drops.rollBoss` is the slot roll.
- **Item levels.** No entry needs a hero level above the boss's own level (the level is the item's hit points, checked on pickup). The one exception is Askara (37), who drops her own level 40 set, as she does today.
- **Counts** come from the levels: early bosses get 2-3 coins and one stack of the zone resource; late bosses get 4-6 coins, 3-6 zone materials and their boss material. These are the numbers for 3 participants. Every `always` count and every `materials` stack becomes `max(1, floor(count * p / 3 + 0.5))` at `p` participants (owner, 2026-12-07; it replaced the first draft's "boss material doubles at 4-7 players" and the fixed coins). Slot items, uniques and trophies stay 1.
- **Participants.** `p` is the number of players whose units dealt damage to the boss or its fight-owned adds, or healed inside the fight area, during the fight that ended in the kill: the rows of the boss damage meter for that fight (`BossMeter.participants(id, gen)`), at least 1. A death with no fight (a script kill of an idle boss) counts 1. Never the players in the game.
- **Expensive resources** are a `materials` chance group of 50-80 %. It holds the refined resources the boss's own recipes need, for example Steel, Cloth and Leather at Cospar, and Hardened Steel, Improved Wood and Quality Leather in Frozen Valley.

## 2. Tables per boss

Columns:

- **Lvl**: the item level (hit points), shown for gear and skill books.
- **Weight or count**: the weight in slots and chance groups, `xN` in `always`; counts are for 3 participants and scale (section 1).
- **At 1-3 players**: the per-kill chance at 1-3 participants (for chance groups, group chance x weight share).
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
| materials 50 % | `I020` Enhancement Stone |  | 1 | 16.7 % | today 35 % |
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
| books slot | `I00X` Book: Soul Warden (was Combat Druid) |  | 25 | 25 % | **new** |
| materials 60 % | `I01K` Steel x2 |  | 1 | 20 % | today 35 % |
| materials 60 % | `I020` Enhancement Stone x2 |  | 1 | 20 % | today 65 % |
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
| materials 60 % | `I020` Enhancement Stone x2 |  | 1 | 20 % | today 47 % |
| materials 60 % | `I01K` Steel |  | 1 | 20 % | **new** |
| trophies | `I019` Key to the East Gate | | x1 | always | unchanged (today 100 %) |

### Amatista

Level 20, Poisonous Lands instance; gates Magic Grove (15-25). Takes the level 15 piece of each of the four Magic Grove sets.

| Group | Item | Lvl | Weight or count | At 1-3 players | Change |
|---|---|---|---|---|---|
| always | `I029` Gold Coin |  | x3 | always | **new** |
| always | `I020` Enhancement Stone |  | x4 | always | today 45 % + 25 % |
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
| always | `I020` Enhancement Stone |  | x3 | always | **new** |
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
| always | `I596` Cospar's Seal |  | x1 | always | today 50 % |
| always | `I5E2` Greater Enhancement Stone |  | x0-3 | 75 % | **new** 2026-12-09, 0-3 since 2026-12-10 |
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
| unique 9.6 % | `I597` Cospar's Gilded Sabre | 35 | 1 | 9.6 % | **new** (G1) |
| trophies | `I581` Cospar Trophy | | x1 | while its chain step is idle | unchanged |

### Askara

Level 37, Frozen Valley (35-45). Caster boss: Askara's set, caster level 35 items.

| Group | Item | Lvl | Weight or count | At 1-3 players | Change |
|---|---|---|---|---|---|
| always | `I029` Gold Coin |  | x4 | always | today 100 % + 50 % |
| always | `I03J` Askara's Silent Veil |  | x1 | always | today 100 % |
| always | `I5E2` Greater Enhancement Stone |  | x0-3 | 75 % | **new** 2026-12-09, 0-3 since 2026-12-10 |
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
| unique 9.6 % | `I03W` Seal of the Demoness | 37 | 1 | 9.6 % | today 12 % |
| trophies | `I582` Askara Trophy | | x1 | while its chain step is idle | unchanged |

### Cronk

Level 41, Frozen Valley (35-45). Agility boss: Packleader's set, Hoarfrost Treads, one melee weapon.

| Group | Item | Lvl | Weight or count | At 1-3 players | Change |
|---|---|---|---|---|---|
| always | `I029` Gold Coin |  | x4 | always | today 100 % + 50 % |
| always | `I03K` Cronk's Fang |  | x2 | always | today 100 % + 50 % |
| always | `I5E2` Greater Enhancement Stone |  | x0-3 | 75 % | **new** 2026-12-09, 0-3 since 2026-12-10 |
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
| unique 9.6 % | `I03X` Collar of the Hound | 41 | 1 | 9.6 % | today 12 % |
| trophies | `I583` Cronk Trophy | | x1 | while its chain step is idle | unchanged |

### Balar

Level 45, Frozen Valley (35-45); gates The Deadly Way (45-55). Strength boss: Frostbound set, Signet, Rimeguard Helm.

| Group | Item | Lvl | Weight or count | At 1-3 players | Change |
|---|---|---|---|---|---|
| always | `I029` Gold Coin |  | x5 | always | today 100 % + 50 % |
| always | `I03L` Balar's Frozen Heart |  | x1 | always | today 100 % |
| always | `I5E3` Superior Enhancement Stone |  | x0-3 | 75 % | **new** 2026-12-09, 0-3 since 2026-12-10 |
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
| unique 8 % | `I03Y` Frostrage, Axe of Balar | 45 | 1 | 8 % | today 10 % |
| trophies | `I584` Balar Trophy | | x1 | while its chain step is idle | unchanged |

### Grif

Level 55, The Deadly Way (45-55). The three boss-only set pieces lead; the three recipe pieces drop finished as the rarer half.

| Group | Item | Lvl | Weight or count | At 1-3 players | Change |
|---|---|---|---|---|---|
| always | `I029` Gold Coin |  | x6 | always | today 100 % + 100 % + 50 % |
| always | `I543` Rotted Heartwood |  | x2 | always | today 100 % + 100 % |
| always | `I5E3` Superior Enhancement Stone |  | x0-3 | 75 % | **new** 2026-12-09, 0-3 since 2026-12-10 |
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
| unique 22.4 % | `I520` Heartwood of Grif | 55 | 10 | 8 % | today 10 % |
| unique 22.4 % | `I521` Ring of the Withered Grove | 55 | 10 | 8 % | today 10 % |
| unique 22.4 % | `I522` Rootrender, Grif's Splinter | 55 | 8 | 6.4 % | today 8 % |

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
| G1 | Cospar, `unique` 12 % | a boss unique below level 37 | **Built 2026-12-07** as `I597` (+30 Damage `A05V`, +12 Strength `A05W`, +3 % Attack Speed `A060`, Parry `A59L` = `AIev` 10 %; 168 VP; one-hand weapon slot like Frostrage; save number 203; `tests/cospar_sabre_test.py`). Spec: **Cospar's Gilded Sabre** (vault draft, `3 Предметы/Предметы/Cospar's Gilded Sabre.md`): level 35, Weapons, Unique, +30 Attack, +12 Strength, +3 % attack speed, [Parry] 10 % evasion (stock Evasion, no Lua); unique budget 6 x 35 - 42 = 168 VP (151-185); 4000 gold like the Frozen Valley uniques; add it to `UNIQUE_ITEMS` | Cospar 5991 → 6473 gold per kill, gear 1.12 per kill like Askara; closes most of the Cospar → Askara step (section 4) |
| G2 | Noaru `recipes` slot | a recipe whose result is level 25-30 (none exist; the slot uses level 20 recipes under Noaru's level 27) | one recipe for a level 25 piece in a slot no level 25 item covers, e.g. **[Recipe] Arcane Singer's Mantle**: Spine, level 25, Intelligence/Mana caster, 110 VP ± 10 %; needs Enhancement Stone 2, Cloth 4, Sharpening Stone 2; scroll 1000 gold; Noaru-only | Noaru's recipe slot gets one entry at its own band (weight 20) |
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
| Cospar | 35 | 5-7 (5.7) | 1.12 | 6471 | 185 | 8-10 (8.7) | 2.12 | 11499 | 15 | 3.0 / 0.00 / 3132 |
| Askara | 37 | 6-8 (6.7) | 1.12 | 7362 | 199 | 9-11 (9.7) | 2.12 | 13352 | 13 | 3.4 / 0.37 / 2048 |
| Cronk | 41 | 6-8 (6.7) | 1.12 | 8012 | 195 | 9-11 (9.7) | 2.12 | 14441 | 13 | 3.4 / 0.37 / 2309 |
| Balar | 45 | 6-8 (6.7) | 1.10 | 8684 | 193 | 9-11 (9.7) | 2.10 | 15459 | 13 | 3.4 / 0.35 / 1991 |
| Grif | 55 | 6-8 (6.9) | 1.28 | 12644 | 230 | 9-11 (9.9) | 2.28 | 21444 | 23 | 4.1 / 0.88 / 5604 |

Since 2026-12-08 every boss has a 12 % `unique` group (`design/boss_uniques.md` section 7): +0.12 kinds per kill and,
at 3 participants, Vulfern +96, Bernaoz +132, Taro +144, Amatista +76 (the Sting left the gear slot), Noaru +360 gold
value (analytic, not re-simulated).

Owner 2026-12-09 ("уменьшить шанс на выпадение уникальных предметов с босса на 20%"): every `unique` group x0.8, weights
unchanged: 12 -> 9.6 (Vulfern to Cronk), Balar 10 -> 8, Grif 28 -> 22.4 (the per-boss tables show the new chances). The
kinds and gold table above keeps the earlier figures: a kill now yields 0.024 (Balar 0.02, Grif 0.056) kinds and 0.2 x
the unique group's gold value less than listed.

Owner 2026-12-09 (Enhancement Stone tiers): Cospar, Askara and Cronk drop `I5E2` Greater Enhancement Stone x3, Balar
and Grif `I5E3` Superior Enhancement Stone x3, in `always` (scaled), modelled on Noaru's `I020` x3. One kind more per
kill: Cospar 6-8 (mean 6.7), Askara and Cronk 7-9 (7.7), Balar 7-9 (7.68), Grif 7-9 (7.82); the mean cap of
`tests/drops_test.lua` is 8 since then.

Owner 2026-12-10 ("Камни с боссов: шанс на 0-3"): those five stone entries are `count = {0, 3}`, a uniform 0..3 per
kill rolled with `GetRandomInt` before the participant scaling (0 stays 0), 1.5 on average for 3 participants. A kill
has the stone 75 % of the time: Cospar 5-8 kinds (mean 6.446), Askara and Cronk 6-9 (7.446), Balar 6-9 (7.43), Grif
6-9 (7.574).

Reading:

- **Value rises with every boss.** Early bosses stay close to today (-6 % to +7 %). Amatista, Noaru and Cospar gain x1.4 to x1.9, and the Frozen Valley bosses and Grif x2.3 to x4.4, because today they drop almost no gear.
- **Kinds per kill** go from 5.5 to 6.9 at 3 players and are never below 5. At 5 players they are 8.5 to 9.9 (at most 11), because the three slots double.
- **No gear list comes out whole in two kills** at 3 or 5 players (0 % in the simulation for every boss).

The 5p columns above are the first draft's scaling (only the boss material doubled). With the participant rule as built (counts and material stacks scaled by `max(1, floor(count * p / 3 + 0.5))`, slots 1 or 2 by participants), the same simulation (20 000 kills, same value rules) gives:

| Boss | Lvl | Kinds 1p | Value 1p | Kinds 3p | Value 3p | Kinds 5p | Gear 5p | Value 5p | Value 5p per participant |
|---|---|---|---|---|---|---|---|---|---|
| Vulfern | 5 | 5-6 (5.5) | 1082 | 5-6 (5.5) | 1234 | 8-9 (8.5) | 2.00 | 2395 | 479 |
| Bernaoz | 10 | 5-6 (5.6) | 1906 | 5-6 (5.6) | 2043 | 8-9 (8.6) | 2.00 | 3986 | 797 |
| Taro | 12 | 5-6 (5.6) | 1941 | 5-6 (5.6) | 2079 | 8-9 (8.6) | 2.00 | 4064 | 813 |
| Amatista | 20 | 5-6 (5.8) | 2033 | 5-6 (5.8) | 2654 | 8-9 (8.8) | 2.00 | 4906 | 981 |
| Noaru | 27 | 5-6 (5.7) | 3340 | 5-6 (5.7) | 3963 | 8-9 (8.7) | 2.00 | 7609 | 1522 |
| Cospar | 35 | 5-7 (5.7) | 5780 | 5-7 (5.7) | 6471 | 8-10 (8.7) | 2.12 | 12189 | 2438 |
| Askara | 37 | 6-8 (6.7) | 6824 | 6-8 (6.7) | 7362 | 9-11 (9.7) | 2.12 | 13889 | 2778 |
| Cronk | 41 | 6-8 (6.7) | 6892 | 6-8 (6.7) | 8012 | 9-11 (9.7) | 2.12 | 14559 | 2912 |
| Balar | 45 | 6-8 (6.7) | 7947 | 6-8 (6.7) | 8684 | 9-11 (9.7) | 2.10 | 16194 | 3239 |
| Grif | 55 | 6-8 (6.9) | 11164 | 6-8 (6.9) | 12644 | 9-11 (9.9) | 2.28 | 22920 | 4584 |

- A solo kill is worth 77-93 % of a 3-participant kill (every scaled count is at least 1, slot items are the same); the whole kill goes to one player, so per head solo is 2.3-2.8 times a 3-participant share.
- Per participant a 5-participant kill (value / 5) is 9-17 % above a 3-participant share (value / 3), because the three slots double while 5 heads share them.

Places where the first draft broke the curve, and the fix:

1. **Vulfern at 5 players.** With three gear entries, the whole list came out in two kills 49 % of the time. Fix: added the two Wolf Forest rings `I00A` and `I00C`.
2. **4-entry gear slots** (Bernaoz, Taro, Cronk, Balar) gave the whole list in two kills 16 % of the time at 5 players. Fix: a 5th entry on each (`I01L`, `I02G`, `I03A`, `I039`).
3. **Noaru.** Today's 10 items plus the two level 25 items made 12 entries and about 35 kills to see them all. Fix: the four level 15 set pieces moved to Amatista, the right level for them. Noaru now has 8 entries and about 22 kills.
4. **Amatista dip.** The first draft (2187) was worth less than Bernaoz (2339). Fixes:
   - The level 15 pieces from Noaru.
   - Level 3 Spellbook at 60 % of the book slot.
   - Enhancement Stone x4 in `always`.
   - Materials at 80 %.
   - Early `always` resources cut to one stack (Leather x2 and Cloth x2 had made Bernaoz and Taro too rich).

   Amatista is now 2654 but still the lowest per level (133), because the level 15-20 items cost 225-820 gold while level 10 shop items cost 725. At 70 gold per item level it would be 3108 (155 per level). The cause is the old prices, not the loot.
5. **Cospar → Askara step** (+1371 gold over 2 levels). Askara is in a new zone and has a unique row; Cospar has no unique. Fixes:
   - Askara's Frost Shards go 3 / 4 / 5 for Askara / Cronk / Balar, and Askara's books are 50/50.
   - G1 (Cospar's Gilded Sabre, built 2026-12-07) brings Cospar to 6471 and the step to +891. The Cospar rows of both tables include it: the simulation's 5991 plus 12 % x 4000 gold (the design's own simulation with the Sabre gave 6473); one kind more at most, gear 1.12 per kill like Askara.

## 5. Rules as built

### Data shape (on top of the creep `groups` format)

```lua
{boss = "askara", groups = {
	{name = "always", always = true, scaled = true, items = {{"I029", count = 4}, "I03J", {"I03I", count = 3}, {"I5E2", count = {0, 3}}}},
	{name = "gear", slot = true, items = {{"I03Q", 30}, {"I03R", 20}, {"I03S", 20}, {"I03B", 15}, {"I03C", 15}}},
	{name = "recipes", slot = true, items = {{"I561", 40}, {"I03Z", 30}, {"I044", 30}}},
	{name = "books", slot = true, items = {{"I037", 50}, {"I038", 50}}},
	{name = "materials", chance = 60, scaled = true, items = {{"I01Y", 1, count = 2}, {"I01W", 1, count = 2}, {"I01X", 1, count = 2}}},
	{name = "unique", chance = 9.6, items = {"I03W"}},
}},
```

- **Group kind.** A group carries exactly one of `always = true`, `slot = true` or `chance = n`. Creep groups keep `chance` only, so `always`, `slot`, `scaled` and `count` are rejected there.
- **`scaled = true`** (on `always` and chance groups, rejected on slots): every count of the group is the number for 3 participants and becomes `Drops.scale(count, p)` = `max(1, floor(count * p / 3 + 0.5))`. The ten rows set it on `always` and `materials`; `unique` and `trophies` have no flag, so a unique or a trophy stays 1.
- **Entries:**
  - In `always`: `"I029"` (count 1) or `{"I029", count = n}`; a weight is rejected.
  - In slot and chance groups: `"I03W"` (weight 1) or `{"I03Q", weight, count = n}`.
  - Any table entry may carry `when`; `{make = ..., weight = n}` stays valid.
- **`count`** is a positive integer (the `{a, b}` form of the first draft is rejected). A stack above the item's stack limit (`ItemStackConfig`: `I020` 5, others 25) is split at spawn, so a large party never loses charges.
- **Slot size:** `Drops.slotSize(p)` = 1 for p <= 3 and 2 otherwise, `p` = the participants of the kill.
- **Participants:** `Drops.participants(def)` = `BossMeter.participants(def.id, def.gen)`: the number of meter rows (players with damage or healing) of the fight with that `gen`, read from the running record or from the one its death finished, 0 without one; the death handler takes `max(1, ...)`. It works in either order of the death handlers: production registers `Boss.init` (its death handler emits `death`, which finishes the meter record) before `Drops.init`, and `tests/boss_loot_participants_test.lua` checks both orders and the order in `trigger_init.lua`. `start` and `respawn` clear the finished count, so a death with no fight since counts 1. Tests replace `Drops.participants` (a hook like `Drops.random`).
- **Trophies.** The `Chain.STEPS` loop appends `{step.trophy, when = function() return Chain.trophyDrops(step.id) end}` to the row's `trophies` group and creates `{name = "trophies", always = true, items = {}}` when the row has none. Taro's key `I019` sits in Taro's `trophies` group.

### Roll (pure, `Drops.rollBoss(groups, players, random)`)

Groups are rolled in table order, and the result is a list of `{entry = compiled entry, count = n}`.

1. **`always`:** every open entry (`when` nil or true), no roll.
2. **Slot:**
   1. The pool is the open entries.
   2. Draw `min(slotSize, #pool)` times with `Drops.pickWeighted(pool, random())`, removing each pick from the pool (one `random()` per pick).
   3. A pool with no open entry drops nothing.
3. **Chance group:** the creep rule: one `random()` against `chance`, one for the pick, and it is skipped when no entry is open.

`random() = 0` makes every chance group hit and every slot take its first entries in order. `random() = 100` makes every chance group below 100 miss and every slot take its last entries. The autotests use these two values.

### Spawn and announce

- `Drops.spawn` takes `{entry, count}` hits (a bare entry still means count 1, so the creep path is unchanged) and returns the items and one `{item, count}` line per hit.
- When the created item has charges (resources, `iuse` 1), it takes the count as charges (more stacks past the stack limit). Otherwise `count` items are made (Gold Coin, keys).
- The announce prints one line per hit: the item name, plus ` x<count>` when the count is above 1.

### Validation (`Drops.compile`, at load)

- A boss row has `boss` and `groups`. An old `items` row is rejected.
- Group names are unique within a row, and every group has at least one entry.
- Slot groups: at least 2 entries; no rawcode twice in one slot; weights above 0.
- A boss row has at least one `always` or slot group with an ungated entry, so a kill is never empty.
- `Drops.verify` walks the boss groups as it walks the creep groups (item exists, maker registered, boss defined).

### Tests and tools

| File | What it checks |
|---|---|
| `tests/drops_test.lua` | `BOSS_TABLE` pins the ten rows against the appendix; kinds per kill at 3 participants (minimum at least 5, mean 5-8 since the stone tiers of 2026-12-09; the Frozen Valley bosses and Grif reach 9 with materials and a unique), three slots per boss, at least 5 gear entries, no rawcode in two groups; slot size 1 at 1-3 and 2 different at 4-7; `Drops.scale` at 1, 3, 5, 7; weight frequencies at 3 and 4 participants (analytic draw-without-replacement odds); chance groups, `when` trophies, a slot smaller than its size; validation errors (count ranges included); count ranges rolled with a stubbed int random (every value, 0 is no hit, scaling after the roll, 0..3 at 25 % each); spawn stacks and coins; `onDeath` at 0, 1, 3 and 5 participants |
| `tests/boss_loot_participants_test.lua` | real `BossMeter` and `Drops`: damage to the boss or an add, or a heal in the fight area, makes a participant; non-user damage and heals outside do not; 5 participants roll 2 items per slot and counts for 5; a death after a respawn or a reset with no fight rolls for 1; both orders of the death handlers; the order in `trigger_init.lua` |
| `tests/item_rules_test.py` | every dropped rawcode is an item of `war3map.w3t`; each boss group holds one kind (`gear` = equipment, `recipes` = `iwbr`, `books` = profession books and `texp` spellbooks, `materials` = `rat3`, `unique` = `Unique` tooltip); `scaled` exactly on `always` and `materials`; no entry above the boss's `Boss.define` level, Askara's level 40 set excepted |
| `autotest/tests/bosses.lua` | `<boss>_respawn_drops_loot` (random 0, 3 participants through the hook, preplaced and respawned kill); `boss_drops_slots` (Cospar at random 100: I029 x4, I596, I5E2 x3, I58D, I595, I038; `BT_WithLoot` maps random 0 / 100 to the low / high end of a count range); `boss_drops_stacks_and_announce` (Vulfern: one stack per material, separate coins, "Gold Coin x2" in the announce); `boss_drops_participants_scale` (Vulfern at 1 and 5 through the hook); `boss_drops_participants_from_damage` (no hook: a Player(0) hero and a Player(1) footman hit Vulfern, the roll sees 2) |
| `autotest/tests/bandit_sets.lua` `bs_cospar_drop_row`, `autotest/tests/deadly_way_items.lua` `dw_grif_loot_row`, `autotest/tests/quest_chains.lua` `chain_trophy_drops_when_idle` | Cospar's Seal, recipe slot and unique group, Grif's book slot and uniques, the chain trophy at random 100 |
| `tests/cospar_sabre_test.py`, `autotest/tests/bandit_sets.lua` `bs_cospar_sabre_*` | the Sabre's data, VP and style; Cospar's unscaled `unique` group, 9.6 % since 2026-12-09 (`tests/drops_test.lua`: 5-8 kinds, mean 6.446 at 3 participants since the 0-3 stones); in game its stats, the unique rule, a forced roll at random 0 dropping it, save and load |
| `tools/item_style.py`, `tools/vault_world.py` | parse the boss groups; the vault prints per group "всегда" / "слот" / "шанс N %" with the counts for 3 participants and which counts scale |

## 6. Open questions for the owner (answered 2026-12-07, see "Owner decisions" at the top)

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
   - *Owner:* scale coins and resources with the participants of the kill instead (section 1). Kinds do not grow with it: a scaled count is one stack or more coins of the same item.
5. **Gaps G1-G3:** make Cospar's Gilded Sabre (G1) in the next items task.
   - *Recommendation:* G1 yes; G2 and G3 only if mid-game feels thin after a playtest.

## Appendix: `BOSSES` as built

Chain trophies are appended to `trophies` by the `Chain.STEPS` loop. The rows are in boss-level order. This is the table in `src/systems/drops.lua`; it differs from the first draft only in the counts (`{a, b}` became `a`, the number for 3 participants) and the `scaled = true` flags.

```lua
local BOSSES = {
	{boss = "vulfern", groups = {
		{name = "always", always = true, scaled = true, items = {{"I029", count = 2}, {"I01F", count = 3}}},
		{name = "gear", slot = true, items = {{"I02A", 15}, {"I00K", 30}, {"I02U", 25}, {"I00A", 15}, {"I00C", 15}}},
		{name = "recipes", slot = true, items = {{"I01B", 40}, {"I01Z", 40}, {"I01M", 20}}},
		{name = "books", slot = true, items = {{"I001", 50}, {"I002", 25}, {"I00Y", 25}}},
		{name = "materials", chance = 50, scaled = true, items = {{"I01H", 1, count = 2}, "I020", "I01J"}},
	}},
	{boss = "bernaoz", groups = {
		{name = "always", always = true, scaled = true, items = {{"I029", count = 3}, "I01J"}},
		{name = "gear", slot = true, items = {{"I012", 20}, {"I00B", 25}, {"I00L", 20}, {"I00J", 20}, {"I01L", 15}}},
		{name = "recipes", slot = true, items = {{"I01M", 50}, {"I01N", 30}, {"I022", 20}}},
		{name = "books", slot = true, items = {{"I00S", 25}, {"I004", 25}, {"I00W", 25}, {"I00X", 25}}},
		{name = "materials", chance = 60, scaled = true, items = {{"I01K", 1, count = 2}, {"I020", 1, count = 2}, "I01I"}},
	}},
	{boss = "taro", groups = {
		{name = "always", always = true, scaled = true, items = {{"I029", count = 3}, "I01I"}},
		{name = "gear", slot = true, items = {{"I02C", 25}, {"I01P", 25}, {"I01O", 20}, {"I000", 15}, {"I02G", 15}}},
		{name = "recipes", slot = true, items = {{"I01N", 50}, {"I01M", 30}, {"I025", 20}}},
		{name = "books", slot = true, items = {{"I00U", 25}, {"I00V", 25}, {"I003", 25}, {"I00Z", 25}}},
		{name = "materials", chance = 60, scaled = true, items = {{"I01J", 1, count = 2}, {"I020", 1, count = 2}, "I01K"}},
		{name = "trophies", always = true, items = {"I019"}},
	}},
	{boss = "amatista", groups = {
		{name = "always", always = true, scaled = true, items = {{"I029", count = 3}, {"I020", count = 4}}},
		{name = "gear", slot = true, items = {{"I02P", 15}, {"I02I", 25}, {"I01E", 15}, {"I024", 15}, {"I026", 15}, {"I02N", 15}}},
		{name = "recipes", slot = true, items = {{"I025", 25}, {"I02Q", 25}, {"I022", 25}, {"I02R", 25}}},
		{name = "books", slot = true, items = {{"I02Y", 40}, {"I035", 60}}},
		{name = "materials", chance = 80, scaled = true, items = {{"I01J", 1, count = 3}, {"I01I", 1, count = 2}, {"I01K", 1, count = 2}}},
	}},
	{boss = "noaru", groups = {
		{name = "always", always = true, scaled = true, items = {{"I029", count = 3}, {"I020", count = 3}}},
		{name = "gear", slot = true, items = {{"I007", 12}, {"I013", 12}, {"I027", 12}, {"I028", 12}, {"I02M", 12}, {"I02O", 12}, {"I02Z", 14}, {"I030", 14}}},
		{name = "recipes", slot = true, items = {{"I02S", 20}, {"I02X", 20}, {"I02W", 20}, {"I02T", 20}, {"I01T", 20}}},
		{name = "books", slot = true, items = {{"I02Y", 20}, {"I035", 40}, {"I037", 40}}},
		{name = "materials", chance = 75, scaled = true, items = {{"I023", 1, count = 3}, {"I01K", 1, count = 3}, {"I01V", 1, count = 3}}},
	}},
	{boss = "cospar", groups = {
		{name = "always", always = true, scaled = true, items = {{"I029", count = 4}, "I596", {"I5E2", count = {0, 3}}}},
		{name = "gear", slot = true, items = {"I588", "I589", "I58A", "I58B", "I58C", "I58D"}},
		{name = "recipes", slot = true, items = {"I593", "I594", "I595"}},
		{name = "books", slot = true, items = {{"I035", 20}, {"I037", 40}, {"I038", 40}}},
		{name = "materials", chance = 60, scaled = true, items = {{"I01K", 1, count = 4}, {"I01I", 1, count = 3}, {"I01J", 1, count = 4}}},
		{name = "unique", chance = 9.6, items = {"I597"}},
	}},
	{boss = "askara", groups = {
		{name = "always", always = true, scaled = true, items = {{"I029", count = 4}, "I03J", {"I03I", count = 3}, {"I5E2", count = {0, 3}}}},
		{name = "gear", slot = true, items = {{"I03Q", 30}, {"I03R", 20}, {"I03S", 20}, {"I03B", 15}, {"I03C", 15}}},
		{name = "recipes", slot = true, items = {{"I561", 40}, {"I03Z", 30}, {"I044", 30}}},
		{name = "books", slot = true, items = {{"I037", 50}, {"I038", 50}}},
		{name = "materials", chance = 60, scaled = true, items = {{"I01Y", 1, count = 2}, {"I01W", 1, count = 2}, {"I01X", 1, count = 2}}},
		{name = "unique", chance = 9.6, items = {"I03W"}},
	}},
	{boss = "cronk", groups = {
		{name = "always", always = true, scaled = true, items = {{"I029", count = 4}, {"I03K", count = 2}, {"I03I", count = 4}, {"I5E2", count = {0, 3}}}},
		{name = "gear", slot = true, items = {{"I03T", 30}, {"I03U", 20}, {"I03V", 20}, {"I03D", 15}, {"I03A", 15}}},
		{name = "recipes", slot = true, items = {{"I562", 40}, {"I040", 30}, {"I045", 30}}},
		{name = "books", slot = true, items = {{"I037", 25}, {"I038", 75}}},
		{name = "materials", chance = 60, scaled = true, items = {{"I01X", 2, count = 2}, {"I01W", 1, count = 2}, {"I01Y", 1, count = 2}}},
		{name = "unique", chance = 9.6, items = {"I03X"}},
	}},
	{boss = "balar", groups = {
		{name = "always", always = true, scaled = true, items = {{"I029", count = 5}, "I03L", {"I03I", count = 5}, {"I5E3", count = {0, 3}}}},
		{name = "gear", slot = true, items = {{"I03P", 30}, {"I03N", 20}, {"I03O", 20}, {"I03E", 15}, {"I039", 15}}},
		{name = "recipes", slot = true, items = {{"I560", 40}, {"I041", 30}, {"I03M", 30}}},
		{name = "books", slot = true, items = {{"I038", 40}, {"I2B1", 60}}},
		{name = "materials", chance = 60, scaled = true, items = {{"I01Y", 2, count = 3}, {"I01W", 1, count = 2}, {"I01X", 1, count = 2}}},
		{name = "unique", chance = 8, items = {"I03Y"}},
	}},
	{boss = "grif", groups = {
		{name = "always", always = true, scaled = true, items = {{"I029", count = 6}, {"I543", count = 2}, {"I540", count = 6}, {"I5E3", count = {0, 3}}}},
		{name = "gear", slot = true, items = {{"I512", 25}, {"I514", 25}, {"I518", 25}, {"I511", 9}, {"I515", 8}, {"I517", 8}}},
		{name = "recipes", slot = true, items = {{"I563", 2}, {"I564", 2}, {"I565", 2}, "I550", "I551", "I552"}},
		{name = "books", slot = true, items = {{"I2B1", 30}, {"I2B2", 30}, {"I2B3", 20}, {"I2U1", 20}}},
		{name = "materials", chance = 60, scaled = true, items = {{"I541", 1, count = 4}, {"I542", 1, count = 4}, {"I01Y", 1, count = 4}}},
		{name = "unique", chance = 22.4, items = {{"I520", 10}, {"I521", 10}, {"I522", 8}}},
	}},
}
```
