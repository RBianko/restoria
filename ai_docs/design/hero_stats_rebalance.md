# Hero stats rebalance: a stat identity per class (design, 2026-12-09)

Owner's request (FIX list, 2026-12-09): "ребаланс статов (сейчас у всех одно и то же)". Reading: the hero attributes
and the flat hero fields of the playable classes follow one template per role, so classes of one kind are copies; each
class (race hero, tier-1 and tier-2 profession) should get its own stat identity inside one power budget. **Applied
2026-12-09** (branch `feat/hero-stat-identity`) with every section 5 question at its default (all 29 heroes, move speed in
the budget, Rider 280, Wrath pays for `umpm` 60, Knight armour 5 / Defender 6). As built: `systems/heroes.md` "Hero
stats"; ops `tools/objops/feat-hero-stat-identity_w3u.json` = section 3.6 except 8 ops whose value equals the stock base:
they are `delete-field`s of the stored field (Berserk `ustr` 22, Soul Warden `uagi` 13, Herald `umvs` 270 on `Hpal`;
Warlock, Druid, Keeper, Prophet `uint` 19, Cursed `ustr` 18 on `Hblm`). The "old" values of section 1 matched the map.
It supersedes the template of `design/profession_stats.md` (2026-12-02) and keeps its other rules.
Numbers come from `map/war3map.w3u` read with `objedit` (absent field = the base object's stock value, read from the
game's `units/unitbalance.slk` through `tools/stock_units.py`'s CASC reader) and were computed by a script; the ops list
in section 3.6 was preview-applied with `objedit apply` on a copy of `war3map.w3u` + `war3mapSkin.w3u` (161 sets, all apply).

## 0. Facts the design rests on

- Gameplay constants (`map/war3mapMisc.txt`): STR = 15 HP and 0.02 HP/s; AGI = 1 % attack speed and **0 armour**
  (`AgiDefenseBonus` 0); INT = 5 mana and 0.04 mana/s; primary attribute = 0.5 attack per point; armour reduces
  physical damage by 0.06 x a / (1 + 0.06 x a). An attribute at level L = base + gain x (L - 1), truncated.
- Every hero has `uhpm` 1, so max HP = 1 + 15 x STR (race heroes 30-70 on top). Max mana = 5 x INT + `umpm`. Armour =
  `udef` (items and passives add on top); no hero sets `udef`, so the stock value applies: `Hpal` copies 2 (confirmed in
  game, `systems/libs.md`: a fresh `H001` has armour 2), `Hblm` / `Hjai` copies 0. Move speed = `umvs`.
- What an attribute feeds besides HP / mana / attack speed / attack:
  - skill numbers `(flat + k x stat) x (1 + spell or heal power)` (`heroes/skill_scaling.lua`): STR (Knight, Soul Warden,
    Rider, Fallen heal, Paladin hits, Defender Retribution), AGI (Archer, Sniper, Herald), INT (every caster and healer,
    Bard's Wind Walk, Paladin heals), `S` = max(STR, AGI) (Wrath), `ATK` (Fallen, Herald), `ARMOR` (Defender);
  - passives (`heroes/passives.lua` and the spell files): Steel Armor 0.04 x STR armour, Call of Courage 0.02 x STR,
    Druid Armour block 0.10 x STR, Spirit of Struggle and Brand of Light % of base STR / INT, Bulwark 0.05 x STR armour,
    Herald crit damage from AGI, Keeper treants from INT, Wrath's Primal Balance (attack = 0.25 x (STR + AGI + INT)) and
    its Bear / Wolf mode (whichever of STR and AGI is higher).
  - **Spell Power, Heal Power, Critical Chance / Damage, Spell Critical, Casting Speed, Dodge, Parry and Block come only
    from items, sets and passives** (`core/stats.lua`): no attribute converts into them. A class's stat identity
    therefore lives in STR / AGI / INT, armour, mana pool and move speed; a caster's spell strength
    from attributes is the "skill stat" column of section 3.4 (the INT its skills scale with).
- **Saves carry no attributes.** Save v2 stores hero type, level, XP, gold, skill levels and items
  (`systems/save_load/save_load.lua`: `HERO_TYPES`, load = `CreateUnit` + `SetHeroLevel` one level at a time + `SetHeroXP`).
  Nothing in `src/` adds permanent attributes (the only `SetHeroStr/Agi/Int` calls are the PK test commands in
  `libs/pk/test_commands.lua`). A loaded hero, and a hero created by a profession swap, gets the new formula at its level.
- Level bands: tier 1 at hero level 10, tier 2 at 40 (`minLevel` of every row), content to 55, tier-2 skill levels at
  40 / 45 / 50 / 55 / 60. Tier-2 skill numbers assume primary ≈ 120 at 40 with gear at 50 % VP (`design/tier2_skills.md`
  section 2); naked primary today is 60 (tier 1) / 79.5 (tier 2) at 40.
- Item VP prices (`Restoria ORPG/3 Предметы/Система VP.md`): attribute 4, armour 15, HP 0.3, mana 0.4, attack speed
  10 per %, move speed 10 per point (boots only).
- Mana costs that bound the physical classes (`amcs`, `w3a`): tier-2 ultimates 100-150 (Rider 120, Defender 100, Fallen
  100, Paladin 150, Wrath 150, Herald 120, Sniper 100) next to 50-100 per regular skill; tier-1 physical kits need at most
  100 (Knight Shield Strike 30 + Call of Courage 70 at level 5).

## 1. Today

Base = level 1, Gain per level. Armour, move speed and `umpm` as the game reads them (stock where unset). `uhpm` is 1
on every profession hero and 65 / 70 / 50 / 30 on Orc / Man / Elf / Elfie. Sum at 40 for race heroes is the formula only.

| Hero | Name | Tier | Primary | Base S / A / I | Gain S / A / I | Armour | Move | `umpm` | Sum at 40 |
|---|---|---|---|---|---|---|---|---|---|
| `H004` | Orc | race | STR | 13 / 9 / 3 | 1 / 1 / 0.25 | 2 | 250 | 20 | 112 |
| `H001` | Man | race | STR | 12 / 5 / 8 | 1 / 0.5 / 0.75 | 2 | 250 | 20 | 112 |
| `H002` | Elf | race | INT | 10 / 10 / 10 | 0.75 / 0.75 / 0.75 | 2 | 270 | 20 | 117 |
| `H00K` | Elfie | race | INT | 7 / 5 / 11 | 0.75 / 0.5 / 1 | 0 | 250 | 20 | 110 |
| `H00A` | Knight | 1 | STR | 21 / 9 / 14 | 1 / 0.5 / 0.75 | 2 | 250 | 0 | 131 |
| `H00B` | Berserk | 1 | STR | 21 / 14 / 9 | 1 / 0.75 / 0.5 | 2 | 250 | 0 | 131 |
| `H00D` | Soul Warden | 1 | STR | 21 / 14 / 9 | 1 / 0.75 / 0.5 | 2 | 250 | 0 | 131 |
| `H00I` | Archer | 1 | AGI | 14 / 21 / 9 | 0.75 / 1 / 0.5 | 0 | 250 | 0 | 131 |
| `H00F` | Shaman | 1 | INT | 14 / 9 / 21 | 0.75 / 0.5 / 1 | 0 | 250 | 0 | 131 |
| `H00J` | Warlock | 1 | INT | 14 / 9 / 21 | 0.75 / 0.5 / 1 | 0 | 250 | 0 | 131 |
| `H00H` | Mage | 1 | INT | 14 / 9 / 21 | 0.75 / 0.5 / 1 | 0 | 250 | 0 | 131 |
| `H00G` | Druid | 1 | INT | 14 / 9 / 21 | 0.75 / 0.5 / 1 | 0 | 250 | 0 | 131 |
| `H00E` | Enchantress | 1 | INT | 14 / 9 / 21 | 0.75 / 0.5 / 1 | 0 | 250 | 0 | 131 |
| `H00L` | Cursed | 1 | INT | 14 / 9 / 21 | 0.75 / 0.5 / 1 | 0 | 250 | 0 | 131 |
| `H00C` | Bard | 1 | INT | 14 / 9 / 21 | 0.75 / 0.5 / 1 | 2 | 290 | 0 | 131 |
| `H00M` | Defender | 2 | STR | 21 / 9 / 14 | 1.5 / 0.6 / 0.9 | 2 | 230 | 0 | 160 |
| `H000` | Fallen | 2 | STR | 21 / 14 / 9 | 1.5 / 0.9 / 0.6 | 2 | 250 | 0 | 160 |
| `H00P` | Paladin | 2 | STR | 21 / 9 / 14 | 1.2 / 0.6 / 1.2 | 2 | 235 | 0 | 159 |
| `H00N` | Rider | 2 | STR | 21 / 14 / 9 | 1.5 / 0.9 / 0.6 | 2 | 250 | 0 | 160 |
| `H00X` | Wrath | 2 | INT | 21 / 14 / 9 | 1.5 / 0.9 / 0.6 | 2 | 250 | 60 | 160 |
| `H00Q` | Herald | 2 | AGI | 14 / 21 / 9 | 0.9 / 1.5 / 0.6 | 2 | 250 | 0 | 160 |
| `H00W` | Sniper | 2 | AGI | 14 / 21 / 9 | 0.9 / 1.5 / 0.6 | 0 | 250 | 0 | 160 |
| `H003` | Overlord | 2 | INT | 14 / 9 / 21 | 0.9 / 0.6 / 1.5 | 0 | 250 | 0 | 160 |
| `H00U` | Sorcerer | 2 | INT | 14 / 9 / 21 | 0.9 / 0.6 / 1.5 | 0 | 250 | 0 | 160 |
| `H00S` | The Seer | 2 | INT | 14 / 9 / 21 | 0.9 / 0.6 / 1.5 | 0 | 250 | 0 | 160 |
| `H2W0` | Warcrafter | 2 | INT | 14 / 9 / 21 | 0.9 / 0.6 / 1.5 | 0 | 250 | 0 | 160 |
| `H00T` | Keeper | 2 | INT | 14 / 9 / 21 | 0.9 / 0.6 / 1.5 | 0 | 250 | 0 | 160 |
| `H00V` | Prophet | 2 | INT | 14 / 9 / 21 | 0.9 / 0.6 / 1.5 | 0 | 250 | 0 | 160 |
| `H02L` | Damned | 2 | INT | 14 / 9 / 21 | 0.9 / 0.6 / 1.5 | 0 | 270 | 0 | 160 |

What is identical:
- **Seven tier-1 INT heroes have one stat line**: Shaman, Warlock, Mage, Druid, Enchantress, Cursed and Bard are all
  14 / 9 / 21 with 0.75 / 0.5 / 1 (Bard differs only by move speed 290 and the melee armour 2).
- **Berserk and Soul Warden** are 21 / 14 / 9 with 1 / 0.75 / 0.5; **Knight** is the same numbers in tank order.
- **Seven tier-2 INT heroes have one stat line**: Overlord, Sorcerer, The Seer, Warcrafter, Keeper, Prophet, Damned
  14 / 9 / 21 with 0.9 / 0.6 / 1.5 (Damned moves 270 only because its `Hjai` base was never given a speed).
- **Rider, Fallen and Wrath** are 21 / 14 / 9 with 1.5 / 0.9 / 0.6 (Wrath adds `umpm` 60 and `upra` INT); **Defender**
  is the same in tank order; **Sniper and Herald** are 14 / 21 / 9 with 0.9 / 1.5 / 0.6.
- Flat fields: armour is 2 on every melee hero and 0 on every ranged one, move speed 250 on all but four, `uhpm` 1 and
  stock regeneration everywhere, `umpm` only on Wrath.
- Result: at 40 every tier-1 hero has 131 attribute points and every tier-2 hero 159-160, and max HP at 40 takes
  two values per tier-1 role (901 STR / 646 INT and AGI) and three per tier-2 (1186 / 1006 / 736). Inside a role only the
  skills differ.

## 2. Principles and the budget

### 2.1 Two budgets, both equal inside a tier

1. **Growth budget (level-dependent), kept as is**: gain sum STR + AGI + INT = **2.25** per level for race and tier-1
   heroes, **3.0** for tier 2. It is what makes tier 2 outgrow tier 1 and what item and skill budgets were built on.
   A class chooses how to split it.
2. **Flat budget (level-independent), in item VP**:

   `FlatVP = 4 x (base STR + AGI + INT) + 15 x (armour - melee baseline) + 1 x (move speed - 250) + 0.4 x umpm + 0.3 x (uhpm - 1)`

   with melee baseline armour 2 (melee is the job that takes hits; a ranged hero has 0 armour and its range), equal to
   **176 ± 4 for every profession hero** (today's 4 x 44) and **128 ± 3 for race heroes** (today's Orc and Man). A class
   buys armour, a mana pool or speed with base attributes, at the prices players see on items.
   - Move speed is priced at **1 VP per point**, not the items' 10: the item price caps boot stacking; at 10 the Bard's
     290 would cost 400 VP, more than twice the whole flat budget.
   - `uhpm` stays 1 on profession heroes and the regeneration fields stay stock: HP comes from STR only.

Both budgets count raw points the same for every class. AGI is worth little to a caster and INT little to a
physical class except as mana, so every class puts its least useful stat at the floor (gain 0.25-0.35); the wasted
share is then about the same size everywhere.

### 2.2 Rules kept or added

- `upra` unchanged on every hero (Wrath keeps INT); the shape-primary stat (STR for Wrath) is the highest attribute from
  the swap level on, up to 125.
- Every gain ≥ 0.25, every base ≥ 4.
- Primary at 40 within ±20 % of the old template (60 / 79.5): with gear adding the same to everyone and half of a skill
  being its flat part, that keeps skill damage within about ±5 % of the tuned numbers. The class that gives up primary
  gets HP, armour, mana or speed for it.
- Physical tier-2 heroes keep INT gain ≥ 0.55 from base 9 (≈ 180 mana at 50): 5 x INT is their only mana and their
  ultimates cost 100-150.
- Tier-2 swap at 40 never lowers an attribute except the two the role demotes (Fallen INT, Herald INT, unchanged
  from 2026-12-02); the tier-1 swap at 10 raises primary and total; tier 2 outgrows its parent.
- **No copies**: no two heroes of one tier share a stat line, and each hero's nearest neighbour in its tier differs by at
  least 15 % at level 40 in HP, mana, armour, attack speed, primary or move speed (section 3.5).

### 2.3 Archetype levers

| Archetype | Gain shape | Flat spend | Classes |
|---|---|---|---|
| Tank | STR 1.25 (T2 1.75), AGI floor | armour 5-6, slower (230-240) | Knight, Defender |
| Bruiser / off-tank | STR first, AGI second | armour 3 | Soul Warden, Wrath |
| HP bruiser | STR 1.8, highest HP | none | Fallen |
| Battle healer | STR = INT | armour 4, slow (235) | Paladin |
| Attack-speed melee | AGI gain ≈ STR gain | armour 1, faster (260) | Berserk |
| Fast melee | STR first, AGI ≥ parent | speed 280 | Rider |
| Assassin | AGI first, STR second | armour 1, speed 270 | Herald |
| Ranged physical | AGI 1.2 / 1.7, low STR | (Sniper speed 265) | Archer, Sniper |
| Glass caster | INT 1.25 / 1.8, STR lowest | none | Mage, Sorcerer |
| Deep-mana caster | INT high, STR low | `umpm` 100 | Warlock, Overlord |
| Armoured caster | INT, STR mid | armour 3 | Shaman, The Seer, Warcrafter |
| Mobile healer | INT, STR mid | speed 260-265 (+ `umpm` 40) | Druid, Keeper, Enchantress, Prophet |
| High-HP caster | STR gain ≈ INT gain | none (Damned speed 270) | Cursed, Damned |
| Fast melee support | INT first, STR second | speed 280 | Bard |

## 3. Proposed

### 3.1 Class identity

| Hero | Class | Identity in one line |
|---|---|---|
| `H004` | Orc | Unchanged: the brawler race hero (STR and AGI). |
| `H001` | Man | Unchanged: the sturdy race hero (STR, INT second). |
| `H002` | Elf | Even stats kept (9 / 9 / 9); stock speed 270 → 250 like every other hero (only Elf and Damned never had a speed set); its budget was 34 VP over (163 vs 128). |
| `H00K` | Elfie | INT race hero; base sum 23 → 28, she was 20 VP under the other race heroes. |
| `H00A` | Knight | The armoured wall: STR 1.25, armour 5, slow; gives up attack speed. |
| `H00B` | Berserk | Attack speed: AGI grows as fast as STR (+56 % attack speed at 40), armour 1, speed 260, almost no mana. |
| `H00D` | Soul Warden | Bruiser with armour 3, balanced STR / AGI, more mana than the Berserk. |
| `H00I` | Archer | Ranged physical: AGI 1.2 (skills and attack speed), the lowest HP of the physical heroes. |
| `H00F` | Shaman | Armoured battle caster: armour 3 (the only tier-1 caster with armour), INT 1.15. |
| `H00J` | Warlock | Deep mana: `umpm` 100 (425 mana at 40), low HP; long DoT fights. |
| `H00H` | Mage | Glass cannon: the highest INT (72 at 40), the lowest caster HP. |
| `H00G` | Druid | Mobile hybrid: speed 265, the highest caster AGI, the lowest caster INT (56 at 40). |
| `H00E` | Enchantress | Mobile healer: speed 260, `umpm` 40, more HP than the Mage. |
| `H00L` | Cursed | High-HP screamer: STR grows as fast as INT (856 HP at 40, +32 %). |
| `H00C` | Bard | Fast melee support: speed 280, STR second for melee, INT 1.0. |
| `H00M` | Defender | The tank: STR 1.75, armour 6 (his skills scale with armour), speed 230. |
| `H000` | Fallen | HP as a resource: STR 1.8, the highest HP of all (1411 at 40), plain armour. |
| `H00P` | Paladin | Battle healer: STR = INT growth 1.3, armour 4, speed 235. |
| `H00N` | Rider | Cavalry: speed 280, the Berserk's attack speed kept, less STR. |
| `H00X` | Wrath | Shapeshifter off-tank: armour 3, mana 60, STR and AGI close (Wolf needs +19 AGI from items, today +31). |
| `H00Q` | Herald | Melee assassin: AGI 1.45 with STR 1.0 to survive in melee, armour 1, speed 270. |
| `H00W` | Sniper | Ranged kiter: AGI 1.7 (the highest AGI), speed 265, low HP. |
| `H003` | Overlord | Deep mana: `umpm` 100 (530 mana at 40), INT 1.75. |
| `H00U` | Sorcerer | Glass cannon: INT 1.8 (95 at 40, the highest INT), the lowest caster HP. |
| `H00S` | The Seer | Armoured control caster: armour 3, INT 1.7. |
| `H2W0` | Warcrafter | War-banner support: armour 3 and STR 1.15 (856 HP), the lowest caster INT. |
| `H00T` | Keeper | Mobile HoT healer: speed 265, the highest caster AGI (30 at 40). |
| `H00V` | Prophet | Mobile healer: speed 260, `umpm` 40, STR 1.1 (826 HP). |
| `H02L` | Damned | High-HP debuffer: STR 1.25 (961 HP at 40) and speed 270 kept from its stock base. |

### 3.2 Fields

| Hero | Name | Tier | Role | Primary | Base S / A / I | Gain S / A / I | Armour | Move | `umpm` | Flat VP |
|---|---|---|---|---|---|---|---|---|---|---|
| `H004` | Orc | race | race hero, levels 1-10 | STR | 13 / 9 / 3 | 1 / 1 / 0.25 | 2 | 250 | 20 | 127.2 |
| `H001` | Man | race | race hero, levels 1-10 | STR | 12 / 5 / 8 | 1 / 0.5 / 0.75 | 2 | 250 | 20 | 128.7 |
| `H002` | Elf | race | race hero, levels 1-10 | INT | 9 / 9 / 9 | 0.75 / 0.75 / 0.75 | 2 | 250 | 20 | 130.7 |
| `H00K` | Elfie | race | race hero, levels 1-10 | INT | 9 / 6 / 13 | 0.75 / 0.5 / 1 | 0 | 250 | 20 | 128.7 |
| `H00A` | Knight | 1 | tank | STR | 19 / 4 / 12 | 1.25 / 0.3 / 0.7 | 5 | 240 | 0 | 175 |
| `H00B` | Berserk | 1 | melee DPS, attack speed | STR | 22 / 17 / 6 | 1 / 1 / 0.25 | 1 | 260 | 0 | 175 |
| `H00D` | Soul Warden | 1 | bruiser, block | STR | 19 / 13 / 8 | 1 / 0.8 / 0.45 | 3 | 250 | 0 | 175 |
| `H00I` | Archer | 1 | ranged physical DPS | AGI | 13 / 21 / 10 | 0.7 / 1.2 / 0.35 | 0 | 250 | 0 | 176 |
| `H00F` | Shaman | 1 | armoured battle caster | INT | 12 / 4 / 17 | 0.8 / 0.3 / 1.15 | 3 | 250 | 0 | 177 |
| `H00J` | Warlock | 1 | deep-mana DoT caster | INT | 11 / 4 / 19 | 0.75 / 0.3 / 1.2 | 0 | 250 | 100 | 176 |
| `H00H` | Mage | 1 | glass-cannon burst | INT | 12 / 8 / 24 | 0.65 / 0.35 / 1.25 | 0 | 250 | 0 | 176 |
| `H00G` | Druid | 1 | mobile hybrid healer | INT | 14 / 7 / 19 | 0.85 / 0.45 / 0.95 | 0 | 265 | 0 | 175 |
| `H00E` | Enchantress | 1 | mobile sturdy healer | INT | 13 / 5 / 20 | 0.85 / 0.3 / 1.1 | 0 | 260 | 40 | 178 |
| `H00L` | Cursed | 1 | close-range screamer | INT | 18 / 5 / 21 | 1 / 0.25 / 1 | 0 | 250 | 0 | 176 |
| `H00C` | Bard | 1 | fast melee support | INT | 13 / 8 / 16 | 0.8 / 0.45 / 1 | 2 | 280 | 0 | 178 |
| `H00M` | Defender | 2 | tank | STR | 19 / 5 / 10 | 1.75 / 0.35 / 0.9 | 6 | 230 | 0 | 176 |
| `H000` | Fallen | 2 | HP bruiser | STR | 24 / 11 / 9 | 1.8 / 0.65 / 0.55 | 2 | 250 | 0 | 176 |
| `H00P` | Paladin | 2 | battle healer | STR | 20 / 7 / 13 | 1.3 / 0.4 / 1.3 | 4 | 235 | 0 | 175 |
| `H00N` | Rider | 2 | fast AoE cavalry | STR | 11 / 16 / 9 | 1.4 / 1.05 / 0.55 | 2 | 280 | 0 | 174 |
| `H00X` | Wrath | 2 | off-tank shapeshifter | INT | 14 / 11 / 9 | 1.4 / 1 / 0.6 | 3 | 250 | 60 | 175 |
| `H00Q` | Herald | 2 | melee assassin | AGI | 13 / 21 / 9 | 1 / 1.45 / 0.55 | 1 | 270 | 0 | 177 |
| `H00W` | Sniper | 2 | ranged kiter | AGI | 12 / 19 / 9 | 0.75 / 1.7 / 0.55 | 0 | 265 | 0 | 175 |
| `H003` | Overlord | 2 | deep-mana DoT caster | INT | 12 / 4 / 18 | 0.9 / 0.35 / 1.75 | 0 | 250 | 100 | 176 |
| `H00U` | Sorcerer | 2 | glass-cannon burst | INT | 11 / 8 / 25 | 0.8 / 0.4 / 1.8 | 0 | 250 | 0 | 176 |
| `H00S` | The Seer | 2 | armoured control caster | INT | 13 / 4 / 16 | 0.9 / 0.4 / 1.7 | 3 | 250 | 0 | 177 |
| `H2W0` | Warcrafter | 2 | war-banner support | INT | 13 / 5 / 15 | 1.15 / 0.45 / 1.4 | 3 | 250 | 0 | 177 |
| `H00T` | Keeper | 2 | mobile HoT healer | INT | 14 / 7 / 19 | 1 / 0.6 / 1.4 | 0 | 265 | 0 | 175 |
| `H00V` | Prophet | 2 | mobile sturdy healer | INT | 13 / 5 / 19 | 1.1 / 0.3 / 1.6 | 0 | 260 | 40 | 174 |
| `H02L` | Damned | 2 | fast, high-HP debuff support | INT | 16 / 5 / 18 | 1.25 / 0.3 / 1.45 | 0 | 270 | 0 | 176 |

### 3.3 Old → new per unit code and field

Fields: `ustr` / `uagi` / `uint` int, `ustp` / `uagp` / `uinp` unreal, `udef` unreal, `umvs` int, `umpm` int. A field
not listed keeps its value. Values equal to the base's stock default (armour 2 on `Hpal`, 0 on `Hblm`, Elf speed 270,
Damned speed 270) are not set; World Editor would prune them anyway.

| Hero | Class | Changes |
|---|---|---|
| `H002` | Elf | `ustr` 10 → 9, `uagi` 10 → 9, `uint` 10 → 9, `umvs` 270 → 250 |
| `H00K` | Elfie | `ustr` 7 → 9, `uagi` 5 → 6, `uint` 11 → 13 |
| `H00A` | Knight | `ustr` 21 → 19, `ustp` 1 → 1.25, `uagi` 9 → 4, `uagp` 0.5 → 0.3, `uint` 14 → 12, `uinp` 0.75 → 0.7, `udef` 2 → 5, `umvs` 250 → 240 |
| `H00B` | Berserk | `ustr` 21 → 22, `uagi` 14 → 17, `uagp` 0.75 → 1, `uint` 9 → 6, `uinp` 0.5 → 0.25, `udef` 2 → 1, `umvs` 250 → 260 |
| `H00D` | Soul Warden | `ustr` 21 → 19, `uagi` 14 → 13, `uagp` 0.75 → 0.8, `uint` 9 → 8, `uinp` 0.5 → 0.45, `udef` 2 → 3 |
| `H00I` | Archer | `ustr` 14 → 13, `ustp` 0.75 → 0.7, `uagp` 1 → 1.2, `uint` 9 → 10, `uinp` 0.5 → 0.35 |
| `H00F` | Shaman | `ustr` 14 → 12, `ustp` 0.75 → 0.8, `uagi` 9 → 4, `uagp` 0.5 → 0.3, `uint` 21 → 17, `uinp` 1 → 1.15, `udef` 0 → 3 |
| `H00J` | Warlock | `ustr` 14 → 11, `uagi` 9 → 4, `uagp` 0.5 → 0.3, `uint` 21 → 19, `uinp` 1 → 1.2, `umpm` 0 → 100 |
| `H00H` | Mage | `ustr` 14 → 12, `ustp` 0.75 → 0.65, `uagi` 9 → 8, `uagp` 0.5 → 0.35, `uint` 21 → 24, `uinp` 1 → 1.25 |
| `H00G` | Druid | `ustp` 0.75 → 0.85, `uagi` 9 → 7, `uagp` 0.5 → 0.45, `uint` 21 → 19, `uinp` 1 → 0.95, `umvs` 250 → 265 |
| `H00E` | Enchantress | `ustr` 14 → 13, `ustp` 0.75 → 0.85, `uagi` 9 → 5, `uagp` 0.5 → 0.3, `uint` 21 → 20, `uinp` 1 → 1.1, `umvs` 250 → 260, `umpm` 0 → 40 |
| `H00L` | Cursed | `ustr` 14 → 18, `ustp` 0.75 → 1, `uagi` 9 → 5, `uagp` 0.5 → 0.25 |
| `H00C` | Bard | `ustr` 14 → 13, `ustp` 0.75 → 0.8, `uagi` 9 → 8, `uagp` 0.5 → 0.45, `uint` 21 → 16, `umvs` 290 → 280 |
| `H00M` | Defender | `ustr` 21 → 19, `ustp` 1.5 → 1.75, `uagi` 9 → 5, `uagp` 0.6 → 0.35, `uint` 14 → 10, `udef` 2 → 6 |
| `H000` | Fallen | `ustr` 21 → 24, `ustp` 1.5 → 1.8, `uagi` 14 → 11, `uagp` 0.9 → 0.65, `uinp` 0.6 → 0.55 |
| `H00P` | Paladin | `ustr` 21 → 20, `ustp` 1.2 → 1.3, `uagi` 9 → 7, `uagp` 0.6 → 0.4, `uint` 14 → 13, `uinp` 1.2 → 1.3, `udef` 2 → 4 |
| `H00N` | Rider | `ustr` 21 → 11, `ustp` 1.5 → 1.4, `uagi` 14 → 16, `uagp` 0.9 → 1.05, `uinp` 0.6 → 0.55, `umvs` 250 → 280 |
| `H00X` | Wrath | `ustr` 21 → 14, `ustp` 1.5 → 1.4, `uagi` 14 → 11, `uagp` 0.9 → 1, `udef` 2 → 3 |
| `H00Q` | Herald | `ustr` 14 → 13, `ustp` 0.9 → 1, `uagp` 1.5 → 1.45, `uinp` 0.6 → 0.55, `udef` 2 → 1, `umvs` 250 → 270 |
| `H00W` | Sniper | `ustr` 14 → 12, `ustp` 0.9 → 0.75, `uagi` 21 → 19, `uagp` 1.5 → 1.7, `uinp` 0.6 → 0.55, `umvs` 250 → 265 |
| `H003` | Overlord | `ustr` 14 → 12, `uagi` 9 → 4, `uagp` 0.6 → 0.35, `uint` 21 → 18, `uinp` 1.5 → 1.75, `umpm` 0 → 100 |
| `H00U` | Sorcerer | `ustr` 14 → 11, `ustp` 0.9 → 0.8, `uagi` 9 → 8, `uagp` 0.6 → 0.4, `uint` 21 → 25, `uinp` 1.5 → 1.8 |
| `H00S` | The Seer | `ustr` 14 → 13, `uagi` 9 → 4, `uagp` 0.6 → 0.4, `uint` 21 → 16, `uinp` 1.5 → 1.7, `udef` 0 → 3 |
| `H2W0` | Warcrafter | `ustr` 14 → 13, `ustp` 0.9 → 1.15, `uagi` 9 → 5, `uagp` 0.6 → 0.45, `uint` 21 → 15, `uinp` 1.5 → 1.4, `udef` 0 → 3 |
| `H00T` | Keeper | `ustp` 0.9 → 1, `uagi` 9 → 7, `uint` 21 → 19, `uinp` 1.5 → 1.4, `umvs` 250 → 265 |
| `H00V` | Prophet | `ustr` 14 → 13, `ustp` 0.9 → 1.1, `uagi` 9 → 5, `uagp` 0.6 → 0.3, `uint` 21 → 19, `uinp` 1.5 → 1.6, `umvs` 250 → 260, `umpm` 0 → 40 |
| `H02L` | Damned | `ustr` 14 → 16, `ustp` 0.9 → 1.25, `uagi` 9 → 5, `uagp` 0.6 → 0.3, `uint` 21 → 18, `uinp` 1.5 → 1.45 |

### 3.4 Attribute totals at 1 / 25 / 40 / 55

STR / AGI / INT (sum); `*` = a level the class never has (race heroes stop at 10, tier 1 starts at 10, tier 2 at 40).

| Hero | Name | L1 S/A/I (sum) | L25 | L40 | L55 | Sum at 40 old → new |
|---|---|---|---|---|---|---|
| `H004` | Orc | 13/9/3 (25) | 37/33/9 (79)* | 52/48/12 (112)* | 67/63/16 (146)* | 112 → 112 |
| `H001` | Man | 12/5/8 (25) | 36/17/26 (79)* | 51/24/37 (112)* | 66/32/48 (146)* | 112 → 112 |
| `H002` | Elf | 9/9/9 (27) | 27/27/27 (81)* | 38/38/38 (114)* | 49/49/49 (147)* | 117 → 114 |
| `H00K` | Elfie | 9/6/13 (28) | 27/18/37 (82)* | 38/25/52 (115)* | 49/33/67 (149)* | 110 → 115 |
| `H00A` | Knight | 19/4/12 (35)* | 49/11/28 (88) | 67/15/39 (121) | 86/20/49 (155) | 131 → 121 |
| `H00B` | Berserk | 22/17/6 (45)* | 46/41/12 (99) | 61/56/15 (132) | 76/71/19 (166) | 131 → 132 |
| `H00D` | Soul Warden | 19/13/8 (40)* | 43/32/18 (93) | 58/44/25 (127) | 73/56/32 (161) | 131 → 127 |
| `H00I` | Archer | 13/21/10 (44)* | 29/49/18 (96) | 40/67/23 (130) | 50/85/28 (163) | 131 → 130 |
| `H00F` | Shaman | 12/4/17 (33)* | 31/11/44 (86) | 43/15/61 (119) | 55/20/79 (154) | 131 → 119 |
| `H00J` | Warlock | 11/4/19 (34)* | 29/11/47 (87) | 40/15/65 (120) | 51/20/83 (154) | 131 → 120 |
| `H00H` | Mage | 12/8/24 (44)* | 27/16/54 (97) | 37/21/72 (130) | 47/26/91 (164) | 131 → 130 |
| `H00G` | Druid | 14/7/19 (40)* | 34/17/41 (92) | 47/24/56 (127) | 59/31/70 (160) | 131 → 127 |
| `H00E` | Enchantress | 13/5/20 (38)* | 33/12/46 (91) | 46/16/62 (124) | 58/21/79 (158) | 131 → 124 |
| `H00L` | Cursed | 18/5/21 (44)* | 42/11/45 (98) | 57/14/60 (131) | 72/18/75 (165) | 131 → 131 |
| `H00C` | Bard | 13/8/16 (37)* | 32/18/40 (90) | 44/25/55 (124) | 56/32/70 (158) | 131 → 124 |
| `H00M` | Defender | 19/5/10 (34)* | 61/13/31 (105)* | 87/18/45 (150) | 113/23/58 (194) | 160 → 150 |
| `H000` | Fallen | 24/11/9 (44)* | 67/26/22 (115)* | 94/36/30 (160) | 121/46/38 (205) | 160 → 160 |
| `H00P` | Paladin | 20/7/13 (40)* | 51/16/44 (111)* | 70/22/63 (155) | 90/28/83 (201) | 159 → 155 |
| `H00N` | Rider | 11/16/9 (36)* | 44/41/22 (107)* | 65/56/30 (151) | 86/72/38 (196) | 160 → 151 |
| `H00X` | Wrath | 14/11/9 (34)* | 47/35/23 (105)* | 68/50/32 (150) | 89/65/41 (195) | 160 → 150 |
| `H00Q` | Herald | 13/21/9 (43)* | 37/55/22 (114)* | 52/77/30 (159) | 67/99/38 (204) | 160 → 159 |
| `H00W` | Sniper | 12/19/9 (40)* | 30/59/22 (111)* | 41/85/30 (156) | 52/110/38 (200) | 160 → 156 |
| `H003` | Overlord | 12/4/18 (34)* | 33/12/60 (105)* | 47/17/86 (150) | 60/22/112 (194) | 160 → 150 |
| `H00U` | Sorcerer | 11/8/25 (44)* | 30/17/68 (115)* | 42/23/95 (160) | 54/29/122 (205) | 160 → 160 |
| `H00S` | The Seer | 13/4/16 (33)* | 34/13/56 (103)* | 48/19/82 (149) | 61/25/107 (193) | 160 → 149 |
| `H2W0` | Warcrafter | 13/5/15 (33)* | 40/15/48 (103)* | 57/22/69 (148) | 75/29/90 (194) | 160 → 148 |
| `H00T` | Keeper | 14/7/19 (40)* | 38/21/52 (111)* | 53/30/73 (156) | 68/39/94 (201) | 160 → 156 |
| `H00V` | Prophet | 13/5/19 (37)* | 39/12/57 (108)* | 55/16/81 (152) | 72/21/105 (198) | 160 → 152 |
| `H02L` | Damned | 16/5/18 (39)* | 46/12/52 (110)* | 64/16/74 (154) | 83/21/96 (200) | 160 → 154 |

Derived values, old → new (no items). HP = 1 + 15 x STR; mana = 5 x INT + `umpm`; attack speed = +AGI %; attack from
stats = 0.5 x primary (Wrath: Primal Balance 0.25 x (STR + AGI + INT)); skill stat = the attribute the class's skills
scale with (Wrath `S`; Defender's armour skills also read the armour column). Spell Power stays item-only.

| Hero | Name | Level | HP old → new | Mana old → new | Armour old → new | Attack speed % (AGI) old → new | Attack from stats old → new | Skill stat old → new | Move old → new |
|---|---|---|---|---|---|---|---|---|---|
| `H00A` | Knight | 25 | 676 → 736 | 160 → 140 | 2 → 5 | 21 → 11 | 22.5 → 24.5 | 45 → 49 | 250 → 240 |
| `H00A` | Knight | 40 | 901 → 1006 | 215 → 195 | 2 → 5 | 28 → 15 | 30 → 33.5 | 60 → 67 | 250 → 240 |
| `H00A` | Knight | 55 | 1126 → 1291 | 270 → 245 | 2 → 5 | 36 → 20 | 37.5 → 43 | 75 → 86 | 250 → 240 |
| `H00B` | Berserk | 25 | 676 → 691 | 105 → 60 | 2 → 1 | 32 → 41 | 22.5 → 23 | 45 → 46 | 250 → 260 |
| `H00B` | Berserk | 40 | 901 → 916 | 140 → 75 | 2 → 1 | 43 → 56 | 30 → 30.5 | 60 → 61 | 250 → 260 |
| `H00B` | Berserk | 55 | 1126 → 1141 | 180 → 95 | 2 → 1 | 54 → 71 | 37.5 → 38 | 75 → 76 | 250 → 260 |
| `H00D` | Soul Warden | 25 | 676 → 646 | 105 → 90 | 2 → 3 | 32 → 32 | 22.5 → 21.5 | 45 → 43 | 250 → 250 |
| `H00D` | Soul Warden | 40 | 901 → 871 | 140 → 125 | 2 → 3 | 43 → 44 | 30 → 29 | 60 → 58 | 250 → 250 |
| `H00D` | Soul Warden | 55 | 1126 → 1096 | 180 → 160 | 2 → 3 | 54 → 56 | 37.5 → 36.5 | 75 → 73 | 250 → 250 |
| `H00I` | Archer | 25 | 481 → 436 | 105 → 90 | 0 → 0 | 45 → 49 | 22.5 → 24.5 | 45 → 49 | 250 → 250 |
| `H00I` | Archer | 40 | 646 → 601 | 140 → 115 | 0 → 0 | 60 → 67 | 30 → 33.5 | 60 → 67 | 250 → 250 |
| `H00I` | Archer | 55 | 811 → 751 | 180 → 140 | 0 → 0 | 75 → 85 | 37.5 → 42.5 | 75 → 85 | 250 → 250 |
| `H00F` | Shaman | 25 | 481 → 466 | 225 → 220 | 0 → 3 | 21 → 11 | 22.5 → 22 | 45 → 44 | 250 → 250 |
| `H00F` | Shaman | 40 | 646 → 646 | 300 → 305 | 0 → 3 | 28 → 15 | 30 → 30.5 | 60 → 61 | 250 → 250 |
| `H00F` | Shaman | 55 | 811 → 826 | 375 → 395 | 0 → 3 | 36 → 20 | 37.5 → 39.5 | 75 → 79 | 250 → 250 |
| `H00J` | Warlock | 25 | 481 → 436 | 225 → 335 | 0 → 0 | 21 → 11 | 22.5 → 23.5 | 45 → 47 | 250 → 250 |
| `H00J` | Warlock | 40 | 646 → 601 | 300 → 425 | 0 → 0 | 28 → 15 | 30 → 32.5 | 60 → 65 | 250 → 250 |
| `H00J` | Warlock | 55 | 811 → 766 | 375 → 515 | 0 → 0 | 36 → 20 | 37.5 → 41.5 | 75 → 83 | 250 → 250 |
| `H00H` | Mage | 25 | 481 → 406 | 225 → 270 | 0 → 0 | 21 → 16 | 22.5 → 27 | 45 → 54 | 250 → 250 |
| `H00H` | Mage | 40 | 646 → 556 | 300 → 360 | 0 → 0 | 28 → 21 | 30 → 36 | 60 → 72 | 250 → 250 |
| `H00H` | Mage | 55 | 811 → 706 | 375 → 455 | 0 → 0 | 36 → 26 | 37.5 → 45.5 | 75 → 91 | 250 → 250 |
| `H00G` | Druid | 25 | 481 → 511 | 225 → 205 | 0 → 0 | 21 → 17 | 22.5 → 20.5 | 45 → 41 | 250 → 265 |
| `H00G` | Druid | 40 | 646 → 706 | 300 → 280 | 0 → 0 | 28 → 24 | 30 → 28 | 60 → 56 | 250 → 265 |
| `H00G` | Druid | 55 | 811 → 886 | 375 → 350 | 0 → 0 | 36 → 31 | 37.5 → 35 | 75 → 70 | 250 → 265 |
| `H00E` | Enchantress | 25 | 481 → 496 | 225 → 270 | 0 → 0 | 21 → 12 | 22.5 → 23 | 45 → 46 | 250 → 260 |
| `H00E` | Enchantress | 40 | 646 → 691 | 300 → 350 | 0 → 0 | 28 → 16 | 30 → 31 | 60 → 62 | 250 → 260 |
| `H00E` | Enchantress | 55 | 811 → 871 | 375 → 435 | 0 → 0 | 36 → 21 | 37.5 → 39.5 | 75 → 79 | 250 → 260 |
| `H00L` | Cursed | 25 | 481 → 631 | 225 → 225 | 0 → 0 | 21 → 11 | 22.5 → 22.5 | 45 → 45 | 250 → 250 |
| `H00L` | Cursed | 40 | 646 → 856 | 300 → 300 | 0 → 0 | 28 → 14 | 30 → 30 | 60 → 60 | 250 → 250 |
| `H00L` | Cursed | 55 | 811 → 1081 | 375 → 375 | 0 → 0 | 36 → 18 | 37.5 → 37.5 | 75 → 75 | 250 → 250 |
| `H00C` | Bard | 25 | 481 → 481 | 225 → 200 | 2 → 2 | 21 → 18 | 22.5 → 20 | 45 → 40 | 290 → 280 |
| `H00C` | Bard | 40 | 646 → 661 | 300 → 275 | 2 → 2 | 28 → 25 | 30 → 27.5 | 60 → 55 | 290 → 280 |
| `H00C` | Bard | 55 | 811 → 841 | 375 → 350 | 2 → 2 | 36 → 32 | 37.5 → 35 | 75 → 70 | 290 → 280 |
| `H00M` | Defender | 40 | 1186 → 1306 | 245 → 225 | 2 → 6 | 32 → 18 | 39.5 → 43.5 | 79 → 87 | 230 → 230 |
| `H00M` | Defender | 55 | 1531 → 1696 | 310 → 290 | 2 → 6 | 41 → 23 | 51 → 56.5 | 102 → 113 | 230 → 230 |
| `H000` | Fallen | 40 | 1186 → 1411 | 160 → 150 | 2 → 2 | 49 → 36 | 39.5 → 47 | 79 → 94 | 250 → 250 |
| `H000` | Fallen | 55 | 1531 → 1816 | 205 → 190 | 2 → 2 | 62 → 46 | 51 → 60.5 | 102 → 121 | 250 → 250 |
| `H00P` | Paladin | 40 | 1006 → 1051 | 300 → 315 | 2 → 4 | 32 → 22 | 33.5 → 35 | 67 → 70 | 235 → 235 |
| `H00P` | Paladin | 55 | 1276 → 1351 | 390 → 415 | 2 → 4 | 41 → 28 | 42.5 → 45 | 85 → 90 | 235 → 235 |
| `H00N` | Rider | 40 | 1186 → 976 | 160 → 150 | 2 → 2 | 49 → 56 | 39.5 → 32.5 | 79 → 65 | 250 → 280 |
| `H00N` | Rider | 55 | 1531 → 1291 | 205 → 190 | 2 → 2 | 62 → 72 | 51 → 43 | 102 → 86 | 250 → 280 |
| `H00X` | Wrath | 40 | 1186 → 1021 | 220 → 220 | 2 → 3 | 49 → 50 | 40 → 37 | 79 → 68 | 250 → 250 |
| `H00X` | Wrath | 55 | 1531 → 1336 | 265 → 265 | 2 → 3 | 62 → 65 | 51 → 48 | 102 → 89 | 250 → 250 |
| `H00Q` | Herald | 40 | 736 → 781 | 160 → 150 | 2 → 1 | 79 → 77 | 39.5 → 38.5 | 79 → 77 | 250 → 270 |
| `H00Q` | Herald | 55 | 931 → 1006 | 205 → 190 | 2 → 1 | 102 → 99 | 51 → 49.5 | 102 → 99 | 250 → 270 |
| `H00W` | Sniper | 40 | 736 → 616 | 160 → 150 | 0 → 0 | 79 → 85 | 39.5 → 42.5 | 79 → 85 | 250 → 265 |
| `H00W` | Sniper | 55 | 931 → 781 | 205 → 190 | 0 → 0 | 102 → 110 | 51 → 55 | 102 → 110 | 250 → 265 |
| `H003` | Overlord | 40 | 736 → 706 | 395 → 530 | 0 → 0 | 32 → 17 | 39.5 → 43 | 79 → 86 | 250 → 250 |
| `H003` | Overlord | 55 | 931 → 901 | 510 → 660 | 0 → 0 | 41 → 22 | 51 → 56 | 102 → 112 | 250 → 250 |
| `H00U` | Sorcerer | 40 | 736 → 631 | 395 → 475 | 0 → 0 | 32 → 23 | 39.5 → 47.5 | 79 → 95 | 250 → 250 |
| `H00U` | Sorcerer | 55 | 931 → 811 | 510 → 610 | 0 → 0 | 41 → 29 | 51 → 61 | 102 → 122 | 250 → 250 |
| `H00S` | The Seer | 40 | 736 → 721 | 395 → 410 | 0 → 3 | 32 → 19 | 39.5 → 41 | 79 → 82 | 250 → 250 |
| `H00S` | The Seer | 55 | 931 → 916 | 510 → 535 | 0 → 3 | 41 → 25 | 51 → 53.5 | 102 → 107 | 250 → 250 |
| `H2W0` | Warcrafter | 40 | 736 → 856 | 395 → 345 | 0 → 3 | 32 → 22 | 39.5 → 34.5 | 79 → 69 | 250 → 250 |
| `H2W0` | Warcrafter | 55 | 931 → 1126 | 510 → 450 | 0 → 3 | 41 → 29 | 51 → 45 | 102 → 90 | 250 → 250 |
| `H00T` | Keeper | 40 | 736 → 796 | 395 → 365 | 0 → 0 | 32 → 30 | 39.5 → 36.5 | 79 → 73 | 250 → 265 |
| `H00T` | Keeper | 55 | 931 → 1021 | 510 → 470 | 0 → 0 | 41 → 39 | 51 → 47 | 102 → 94 | 250 → 265 |
| `H00V` | Prophet | 40 | 736 → 826 | 395 → 445 | 0 → 0 | 32 → 16 | 39.5 → 40.5 | 79 → 81 | 250 → 260 |
| `H00V` | Prophet | 55 | 931 → 1081 | 510 → 565 | 0 → 0 | 41 → 21 | 51 → 52.5 | 102 → 105 | 250 → 260 |
| `H02L` | Damned | 40 | 736 → 961 | 395 → 370 | 0 → 0 | 32 → 16 | 39.5 → 37 | 79 → 74 | 270 → 270 |
| `H02L` | Damned | 55 | 931 → 1246 | 510 → 480 | 0 → 0 | 41 → 21 | 51 → 48 | 102 → 96 | 270 → 270 |

### 3.5 Swaps and distinctness

Attributes at the swap level, parent → child (the test rule: tier 2 lowers only Fallen INT and Herald INT).

| Swap | Level | Parent S/A/I | Child S/A/I | Change | Armour |
|---|---|---|---|---|---|
| Man → Knight | 10 | 21/9/14 (44) | 30/6/18 (54) | +9/-3/+4 | armour 2 → 5 |
| Orc → Berserk | 10 | 22/18/5 (45) | 31/26/8 (65) | +9/+8/+3 | armour 2 → 1 |
| Elf → Soul Warden | 10 | 15/15/15 (45) | 28/20/12 (60) | +13/+5/-3 | armour 2 → 3 |
| Elfie → Archer | 10 | 15/10/22 (47) | 19/31/13 (63) | +4/+21/-9 | armour 0 → 0 |
| Orc → Shaman | 10 | 22/18/5 (45) | 19/6/27 (52) | -3/-12/+22 | armour 2 → 3 |
| Man → Warlock | 10 | 21/9/14 (44) | 17/6/29 (52) | -4/-3/+15 | armour 2 → 0 |
| Elf → Mage | 10 | 15/15/15 (45) | 17/11/35 (63) | +2/-4/+20 | armour 2 → 0 |
| Elf → Druid | 10 | 15/15/15 (45) | 21/11/27 (59) | +6/-4/+12 | armour 2 → 0 |
| Elfie → Enchantress | 10 | 15/10/22 (47) | 20/7/29 (56) | +5/-3/+7 | armour 0 → 0 |
| Elfie → Cursed | 10 | 15/10/22 (47) | 27/7/30 (64) | +12/-3/+8 | armour 0 → 0 |
| Elfie → Bard | 10 | 15/10/22 (47) | 20/12/25 (57) | +5/+2/+3 | armour 0 → 2 |
| Knight → Defender | 40 | 67/15/39 (121) | 87/18/45 (150) | +20/+3/+6 | armour 5 → 6 |
| Knight → Fallen | 40 | 67/15/39 (121) | 94/36/30 (160) | +27/+21/-9 | armour 5 → 2 |
| Knight → Paladin | 40 | 67/15/39 (121) | 70/22/63 (155) | +3/+7/+24 | armour 5 → 4 |
| Berserk → Rider | 40 | 61/56/15 (132) | 65/56/30 (151) | +4/+0/+15 | armour 1 → 2 |
| Soul Warden → Wrath | 40 | 58/44/25 (127) | 68/50/32 (150) | +10/+6/+7 | armour 3 → 3 |
| Bard → Herald | 40 | 44/25/55 (124) | 52/77/30 (159) | +8/+52/-25 | armour 2 → 1 |
| Archer → Sniper | 40 | 40/67/23 (130) | 41/85/30 (156) | +1/+18/+7 | armour 0 → 0 |
| Warlock → Overlord | 40 | 40/15/65 (120) | 47/17/86 (150) | +7/+2/+21 | armour 0 → 0 |
| Mage → Sorcerer | 40 | 37/21/72 (130) | 42/23/95 (160) | +5/+2/+23 | armour 0 → 0 |
| Shaman → The Seer | 40 | 43/15/61 (119) | 48/19/82 (149) | +5/+4/+21 | armour 3 → 3 |
| Shaman → Warcrafter | 40 | 43/15/61 (119) | 57/22/69 (148) | +14/+7/+8 | armour 3 → 3 |
| Druid → Keeper | 40 | 47/24/56 (127) | 53/30/73 (156) | +6/+6/+17 | armour 0 → 0 |
| Enchantress → Prophet | 40 | 46/16/62 (124) | 55/16/81 (152) | +9/+0/+19 | armour 0 → 0 |
| Cursed → Damned | 40 | 57/14/60 (131) | 64/16/74 (154) | +7/+2/+14 | armour 0 → 0 |

The tier-1 swap still drops a secondary stat by up to 12 (Orc → Shaman AGI; the Orc grows AGI 1.0); primary and total
always rise. Armour drops at three tier-2 swaps where the role changes: Knight → Fallen 5 → 2 and Knight → Paladin 5 → 4 (leaving
the tank role; the Fallen's HP +40 % more than covers it), Bard → Herald 2 → 1 (assassin).

Nearest neighbour in the same tier at level 40 (largest relative difference over HP, mana, armour, attack speed, primary,
move speed; ≥ 0.15 required):

| Tier | Hero | Nearest | Distance |
|---|---|---|---|
| 1 | Knight | Shaman | 0.40 |
| 1 | Berserk | Soul Warden | 0.66 |
| 1 | Soul Warden | Bard | 0.55 |
| 1 | Archer | Druid | 0.63 |
| 1 | Shaman | Bard | 0.39 |
| 1 | Warlock | Enchantress | 0.18 |
| 1 | Mage | Druid | 0.22 |
| 1 | Druid | Mage | 0.22 |
| 1 | Enchantress | Warlock | 0.18 |
| 1 | Cursed | Enchantress | 0.19 |
| 1 | Bard | Shaman | 0.39 |
| 2 | Defender | Paladin | 0.33 |
| 2 | Fallen | Wrath | 0.33 |
| 2 | Paladin | Warcrafter | 0.25 |
| 2 | Rider | Wrath | 0.33 |
| 2 | Wrath | Fallen | 0.33 |
| 2 | Herald | Rider | 0.50 |
| 2 | Sniper | Keeper | 0.64 |
| 2 | Overlord | Prophet | 0.16 |
| 2 | Sorcerer | Keeper | 0.23 |
| 2 | The Seer | Warcrafter | 0.16 |
| 2 | Warcrafter | The Seer | 0.16 |
| 2 | Keeper | Sorcerer | 0.23 |
| 2 | Prophet | Overlord | 0.16 |
| 2 | Damned | Prophet | 0.17 |

### 3.6 Ops (`tools/objops/feat-hero-stat-identity_w3u.json` when applied)

```json
[
  {"op": "set", "obj": "H002", "field": "ustr", "level": 0, "type": "int", "value": 9},
  {"op": "set", "obj": "H002", "field": "uagi", "level": 0, "type": "int", "value": 9},
  {"op": "set", "obj": "H002", "field": "uint", "level": 0, "type": "int", "value": 9},
  {"op": "set", "obj": "H002", "field": "umvs", "level": 0, "type": "int", "value": 250},
  {"op": "set", "obj": "H00K", "field": "ustr", "level": 0, "type": "int", "value": 9},
  {"op": "set", "obj": "H00K", "field": "uagi", "level": 0, "type": "int", "value": 6},
  {"op": "set", "obj": "H00K", "field": "uint", "level": 0, "type": "int", "value": 13},
  {"op": "set", "obj": "H00A", "field": "ustr", "level": 0, "type": "int", "value": 19},
  {"op": "set", "obj": "H00A", "field": "ustp", "level": 0, "type": "unreal", "value": 1.25},
  {"op": "set", "obj": "H00A", "field": "uagi", "level": 0, "type": "int", "value": 4},
  {"op": "set", "obj": "H00A", "field": "uagp", "level": 0, "type": "unreal", "value": 0.3},
  {"op": "set", "obj": "H00A", "field": "uint", "level": 0, "type": "int", "value": 12},
  {"op": "set", "obj": "H00A", "field": "uinp", "level": 0, "type": "unreal", "value": 0.7},
  {"op": "set", "obj": "H00A", "field": "udef", "level": 0, "type": "unreal", "value": 5.0},
  {"op": "set", "obj": "H00A", "field": "umvs", "level": 0, "type": "int", "value": 240},
  {"op": "set", "obj": "H00B", "field": "ustr", "level": 0, "type": "int", "value": 22},
  {"op": "set", "obj": "H00B", "field": "uagi", "level": 0, "type": "int", "value": 17},
  {"op": "set", "obj": "H00B", "field": "uagp", "level": 0, "type": "unreal", "value": 1.0},
  {"op": "set", "obj": "H00B", "field": "uint", "level": 0, "type": "int", "value": 6},
  {"op": "set", "obj": "H00B", "field": "uinp", "level": 0, "type": "unreal", "value": 0.25},
  {"op": "set", "obj": "H00B", "field": "udef", "level": 0, "type": "unreal", "value": 1.0},
  {"op": "set", "obj": "H00B", "field": "umvs", "level": 0, "type": "int", "value": 260},
  {"op": "set", "obj": "H00D", "field": "ustr", "level": 0, "type": "int", "value": 19},
  {"op": "set", "obj": "H00D", "field": "uagi", "level": 0, "type": "int", "value": 13},
  {"op": "set", "obj": "H00D", "field": "uagp", "level": 0, "type": "unreal", "value": 0.8},
  {"op": "set", "obj": "H00D", "field": "uint", "level": 0, "type": "int", "value": 8},
  {"op": "set", "obj": "H00D", "field": "uinp", "level": 0, "type": "unreal", "value": 0.45},
  {"op": "set", "obj": "H00D", "field": "udef", "level": 0, "type": "unreal", "value": 3.0},
  {"op": "set", "obj": "H00I", "field": "ustr", "level": 0, "type": "int", "value": 13},
  {"op": "set", "obj": "H00I", "field": "ustp", "level": 0, "type": "unreal", "value": 0.7},
  {"op": "set", "obj": "H00I", "field": "uagp", "level": 0, "type": "unreal", "value": 1.2},
  {"op": "set", "obj": "H00I", "field": "uint", "level": 0, "type": "int", "value": 10},
  {"op": "set", "obj": "H00I", "field": "uinp", "level": 0, "type": "unreal", "value": 0.35},
  {"op": "set", "obj": "H00F", "field": "ustr", "level": 0, "type": "int", "value": 12},
  {"op": "set", "obj": "H00F", "field": "ustp", "level": 0, "type": "unreal", "value": 0.8},
  {"op": "set", "obj": "H00F", "field": "uagi", "level": 0, "type": "int", "value": 4},
  {"op": "set", "obj": "H00F", "field": "uagp", "level": 0, "type": "unreal", "value": 0.3},
  {"op": "set", "obj": "H00F", "field": "uint", "level": 0, "type": "int", "value": 17},
  {"op": "set", "obj": "H00F", "field": "uinp", "level": 0, "type": "unreal", "value": 1.15},
  {"op": "set", "obj": "H00F", "field": "udef", "level": 0, "type": "unreal", "value": 3.0},
  {"op": "set", "obj": "H00J", "field": "ustr", "level": 0, "type": "int", "value": 11},
  {"op": "set", "obj": "H00J", "field": "uagi", "level": 0, "type": "int", "value": 4},
  {"op": "set", "obj": "H00J", "field": "uagp", "level": 0, "type": "unreal", "value": 0.3},
  {"op": "set", "obj": "H00J", "field": "uint", "level": 0, "type": "int", "value": 19},
  {"op": "set", "obj": "H00J", "field": "uinp", "level": 0, "type": "unreal", "value": 1.2},
  {"op": "set", "obj": "H00J", "field": "umpm", "level": 0, "type": "int", "value": 100},
  {"op": "set", "obj": "H00H", "field": "ustr", "level": 0, "type": "int", "value": 12},
  {"op": "set", "obj": "H00H", "field": "ustp", "level": 0, "type": "unreal", "value": 0.65},
  {"op": "set", "obj": "H00H", "field": "uagi", "level": 0, "type": "int", "value": 8},
  {"op": "set", "obj": "H00H", "field": "uagp", "level": 0, "type": "unreal", "value": 0.35},
  {"op": "set", "obj": "H00H", "field": "uint", "level": 0, "type": "int", "value": 24},
  {"op": "set", "obj": "H00H", "field": "uinp", "level": 0, "type": "unreal", "value": 1.25},
  {"op": "set", "obj": "H00G", "field": "ustp", "level": 0, "type": "unreal", "value": 0.85},
  {"op": "set", "obj": "H00G", "field": "uagi", "level": 0, "type": "int", "value": 7},
  {"op": "set", "obj": "H00G", "field": "uagp", "level": 0, "type": "unreal", "value": 0.45},
  {"op": "set", "obj": "H00G", "field": "uint", "level": 0, "type": "int", "value": 19},
  {"op": "set", "obj": "H00G", "field": "uinp", "level": 0, "type": "unreal", "value": 0.95},
  {"op": "set", "obj": "H00G", "field": "umvs", "level": 0, "type": "int", "value": 265},
  {"op": "set", "obj": "H00E", "field": "ustr", "level": 0, "type": "int", "value": 13},
  {"op": "set", "obj": "H00E", "field": "ustp", "level": 0, "type": "unreal", "value": 0.85},
  {"op": "set", "obj": "H00E", "field": "uagi", "level": 0, "type": "int", "value": 5},
  {"op": "set", "obj": "H00E", "field": "uagp", "level": 0, "type": "unreal", "value": 0.3},
  {"op": "set", "obj": "H00E", "field": "uint", "level": 0, "type": "int", "value": 20},
  {"op": "set", "obj": "H00E", "field": "uinp", "level": 0, "type": "unreal", "value": 1.1},
  {"op": "set", "obj": "H00E", "field": "umvs", "level": 0, "type": "int", "value": 260},
  {"op": "set", "obj": "H00E", "field": "umpm", "level": 0, "type": "int", "value": 40},
  {"op": "set", "obj": "H00L", "field": "ustr", "level": 0, "type": "int", "value": 18},
  {"op": "set", "obj": "H00L", "field": "ustp", "level": 0, "type": "unreal", "value": 1.0},
  {"op": "set", "obj": "H00L", "field": "uagi", "level": 0, "type": "int", "value": 5},
  {"op": "set", "obj": "H00L", "field": "uagp", "level": 0, "type": "unreal", "value": 0.25},
  {"op": "set", "obj": "H00C", "field": "ustr", "level": 0, "type": "int", "value": 13},
  {"op": "set", "obj": "H00C", "field": "ustp", "level": 0, "type": "unreal", "value": 0.8},
  {"op": "set", "obj": "H00C", "field": "uagi", "level": 0, "type": "int", "value": 8},
  {"op": "set", "obj": "H00C", "field": "uagp", "level": 0, "type": "unreal", "value": 0.45},
  {"op": "set", "obj": "H00C", "field": "uint", "level": 0, "type": "int", "value": 16},
  {"op": "set", "obj": "H00C", "field": "umvs", "level": 0, "type": "int", "value": 280},
  {"op": "set", "obj": "H00M", "field": "ustr", "level": 0, "type": "int", "value": 19},
  {"op": "set", "obj": "H00M", "field": "ustp", "level": 0, "type": "unreal", "value": 1.75},
  {"op": "set", "obj": "H00M", "field": "uagi", "level": 0, "type": "int", "value": 5},
  {"op": "set", "obj": "H00M", "field": "uagp", "level": 0, "type": "unreal", "value": 0.35},
  {"op": "set", "obj": "H00M", "field": "uint", "level": 0, "type": "int", "value": 10},
  {"op": "set", "obj": "H00M", "field": "udef", "level": 0, "type": "unreal", "value": 6.0},
  {"op": "set", "obj": "H000", "field": "ustr", "level": 0, "type": "int", "value": 24},
  {"op": "set", "obj": "H000", "field": "ustp", "level": 0, "type": "unreal", "value": 1.8},
  {"op": "set", "obj": "H000", "field": "uagi", "level": 0, "type": "int", "value": 11},
  {"op": "set", "obj": "H000", "field": "uagp", "level": 0, "type": "unreal", "value": 0.65},
  {"op": "set", "obj": "H000", "field": "uinp", "level": 0, "type": "unreal", "value": 0.55},
  {"op": "set", "obj": "H00P", "field": "ustr", "level": 0, "type": "int", "value": 20},
  {"op": "set", "obj": "H00P", "field": "ustp", "level": 0, "type": "unreal", "value": 1.3},
  {"op": "set", "obj": "H00P", "field": "uagi", "level": 0, "type": "int", "value": 7},
  {"op": "set", "obj": "H00P", "field": "uagp", "level": 0, "type": "unreal", "value": 0.4},
  {"op": "set", "obj": "H00P", "field": "uint", "level": 0, "type": "int", "value": 13},
  {"op": "set", "obj": "H00P", "field": "uinp", "level": 0, "type": "unreal", "value": 1.3},
  {"op": "set", "obj": "H00P", "field": "udef", "level": 0, "type": "unreal", "value": 4.0},
  {"op": "set", "obj": "H00N", "field": "ustr", "level": 0, "type": "int", "value": 11},
  {"op": "set", "obj": "H00N", "field": "ustp", "level": 0, "type": "unreal", "value": 1.4},
  {"op": "set", "obj": "H00N", "field": "uagi", "level": 0, "type": "int", "value": 16},
  {"op": "set", "obj": "H00N", "field": "uagp", "level": 0, "type": "unreal", "value": 1.05},
  {"op": "set", "obj": "H00N", "field": "uinp", "level": 0, "type": "unreal", "value": 0.55},
  {"op": "set", "obj": "H00N", "field": "umvs", "level": 0, "type": "int", "value": 280},
  {"op": "set", "obj": "H00X", "field": "ustr", "level": 0, "type": "int", "value": 14},
  {"op": "set", "obj": "H00X", "field": "ustp", "level": 0, "type": "unreal", "value": 1.4},
  {"op": "set", "obj": "H00X", "field": "uagi", "level": 0, "type": "int", "value": 11},
  {"op": "set", "obj": "H00X", "field": "uagp", "level": 0, "type": "unreal", "value": 1.0},
  {"op": "set", "obj": "H00X", "field": "udef", "level": 0, "type": "unreal", "value": 3.0},
  {"op": "set", "obj": "H00Q", "field": "ustr", "level": 0, "type": "int", "value": 13},
  {"op": "set", "obj": "H00Q", "field": "ustp", "level": 0, "type": "unreal", "value": 1.0},
  {"op": "set", "obj": "H00Q", "field": "uagp", "level": 0, "type": "unreal", "value": 1.45},
  {"op": "set", "obj": "H00Q", "field": "uinp", "level": 0, "type": "unreal", "value": 0.55},
  {"op": "set", "obj": "H00Q", "field": "udef", "level": 0, "type": "unreal", "value": 1.0},
  {"op": "set", "obj": "H00Q", "field": "umvs", "level": 0, "type": "int", "value": 270},
  {"op": "set", "obj": "H00W", "field": "ustr", "level": 0, "type": "int", "value": 12},
  {"op": "set", "obj": "H00W", "field": "ustp", "level": 0, "type": "unreal", "value": 0.75},
  {"op": "set", "obj": "H00W", "field": "uagi", "level": 0, "type": "int", "value": 19},
  {"op": "set", "obj": "H00W", "field": "uagp", "level": 0, "type": "unreal", "value": 1.7},
  {"op": "set", "obj": "H00W", "field": "uinp", "level": 0, "type": "unreal", "value": 0.55},
  {"op": "set", "obj": "H00W", "field": "umvs", "level": 0, "type": "int", "value": 265},
  {"op": "set", "obj": "H003", "field": "ustr", "level": 0, "type": "int", "value": 12},
  {"op": "set", "obj": "H003", "field": "uagi", "level": 0, "type": "int", "value": 4},
  {"op": "set", "obj": "H003", "field": "uagp", "level": 0, "type": "unreal", "value": 0.35},
  {"op": "set", "obj": "H003", "field": "uint", "level": 0, "type": "int", "value": 18},
  {"op": "set", "obj": "H003", "field": "uinp", "level": 0, "type": "unreal", "value": 1.75},
  {"op": "set", "obj": "H003", "field": "umpm", "level": 0, "type": "int", "value": 100},
  {"op": "set", "obj": "H00U", "field": "ustr", "level": 0, "type": "int", "value": 11},
  {"op": "set", "obj": "H00U", "field": "ustp", "level": 0, "type": "unreal", "value": 0.8},
  {"op": "set", "obj": "H00U", "field": "uagi", "level": 0, "type": "int", "value": 8},
  {"op": "set", "obj": "H00U", "field": "uagp", "level": 0, "type": "unreal", "value": 0.4},
  {"op": "set", "obj": "H00U", "field": "uint", "level": 0, "type": "int", "value": 25},
  {"op": "set", "obj": "H00U", "field": "uinp", "level": 0, "type": "unreal", "value": 1.8},
  {"op": "set", "obj": "H00S", "field": "ustr", "level": 0, "type": "int", "value": 13},
  {"op": "set", "obj": "H00S", "field": "uagi", "level": 0, "type": "int", "value": 4},
  {"op": "set", "obj": "H00S", "field": "uagp", "level": 0, "type": "unreal", "value": 0.4},
  {"op": "set", "obj": "H00S", "field": "uint", "level": 0, "type": "int", "value": 16},
  {"op": "set", "obj": "H00S", "field": "uinp", "level": 0, "type": "unreal", "value": 1.7},
  {"op": "set", "obj": "H00S", "field": "udef", "level": 0, "type": "unreal", "value": 3.0},
  {"op": "set", "obj": "H2W0", "field": "ustr", "level": 0, "type": "int", "value": 13},
  {"op": "set", "obj": "H2W0", "field": "ustp", "level": 0, "type": "unreal", "value": 1.15},
  {"op": "set", "obj": "H2W0", "field": "uagi", "level": 0, "type": "int", "value": 5},
  {"op": "set", "obj": "H2W0", "field": "uagp", "level": 0, "type": "unreal", "value": 0.45},
  {"op": "set", "obj": "H2W0", "field": "uint", "level": 0, "type": "int", "value": 15},
  {"op": "set", "obj": "H2W0", "field": "uinp", "level": 0, "type": "unreal", "value": 1.4},
  {"op": "set", "obj": "H2W0", "field": "udef", "level": 0, "type": "unreal", "value": 3.0},
  {"op": "set", "obj": "H00T", "field": "ustp", "level": 0, "type": "unreal", "value": 1.0},
  {"op": "set", "obj": "H00T", "field": "uagi", "level": 0, "type": "int", "value": 7},
  {"op": "set", "obj": "H00T", "field": "uint", "level": 0, "type": "int", "value": 19},
  {"op": "set", "obj": "H00T", "field": "uinp", "level": 0, "type": "unreal", "value": 1.4},
  {"op": "set", "obj": "H00T", "field": "umvs", "level": 0, "type": "int", "value": 265},
  {"op": "set", "obj": "H00V", "field": "ustr", "level": 0, "type": "int", "value": 13},
  {"op": "set", "obj": "H00V", "field": "ustp", "level": 0, "type": "unreal", "value": 1.1},
  {"op": "set", "obj": "H00V", "field": "uagi", "level": 0, "type": "int", "value": 5},
  {"op": "set", "obj": "H00V", "field": "uagp", "level": 0, "type": "unreal", "value": 0.3},
  {"op": "set", "obj": "H00V", "field": "uint", "level": 0, "type": "int", "value": 19},
  {"op": "set", "obj": "H00V", "field": "uinp", "level": 0, "type": "unreal", "value": 1.6},
  {"op": "set", "obj": "H00V", "field": "umvs", "level": 0, "type": "int", "value": 260},
  {"op": "set", "obj": "H00V", "field": "umpm", "level": 0, "type": "int", "value": 40},
  {"op": "set", "obj": "H02L", "field": "ustr", "level": 0, "type": "int", "value": 16},
  {"op": "set", "obj": "H02L", "field": "ustp", "level": 0, "type": "unreal", "value": 1.25},
  {"op": "set", "obj": "H02L", "field": "uagi", "level": 0, "type": "int", "value": 5},
  {"op": "set", "obj": "H02L", "field": "uagp", "level": 0, "type": "unreal", "value": 0.3},
  {"op": "set", "obj": "H02L", "field": "uint", "level": 0, "type": "int", "value": 18},
  {"op": "set", "obj": "H02L", "field": "uinp", "level": 0, "type": "unreal", "value": 1.45}
]
```

### 3.7 Notes for the implementer

- **Largest moves at 40**: Rider STR 79 → 65 (HP 1186 → 976, about -8 % on its STR skills) for speed 280 and the
  Berserk's attack speed; Wrath HP 1186 → 1021 and `S` 79 → 68, because today it carries `umpm` 60 on top of the full
  template (200 VP) and now pays for it inside 176; Fallen HP +19 %, Defender +10 % with armour 6, Cursed +32 %, Damned
  +31 %; Archer -7 % HP for +12 % AGI; Mage / Sorcerer -14 % / -14 % HP for +20 % / +20 % INT; Knight attack speed
  +28 % → +15 %.
- Wrath code is unchanged: `SoulWarden.PRIMAL_SHARE` 0.25 sums all three stats, so the shape does not matter for its
  attack (37 at 40, today 40); Bear stays the default (STR 68 vs AGI 50).
- Nothing in `src/` changes. `tools/vault_export.py` does not show hero stats; run it anyway with the commit.
- Not touched, noticed: attack fields (Rider and Damned still use the stock `Hpal` 2d6 / `Hjai` 2d4 with attack type
  hero), defense types (`udty` medium / large / normal / none: equal against Normal, Pierce and Magic in this map's
  table, they differ only against Siege), regeneration fields.

## 4. Tests to change and in-game checks

Plain (`tests/hero_stats_test.py`):
- Replace `BASE`, `GAINS`, `PALADIN_GAINS`, `ORDER` and the per-role check with one table `HEROES = {code: (base S/A/I,
  gain S/A/I, armour, move, umpm)}` copied from section 3.2, for the 25 profession heroes and the 4 race heroes; read
  through stock defaults (add `udef`, `umvs`, `umpm` to `STOCK` for `Hpal` 2 / 270 / 0, `Hblm` 0 / 300 / 0, and a `Hjai`
  row: 15 / 1.8, 17 / 1.0, 19 / 3.2, INT, 0 / 270 / 0).
- New invariants: gain sum 2.25 / 3.0 exact; `FlatVP` 176 ± 4 (race heroes 128 ± 3); primary (Wrath `S`) at 40
  within ±20 % of 60 / 79.5; every gain ≥ 0.25 and base ≥ 4; no two heroes of a tier with the same row;
  nearest-neighbour distance ≥ 0.15 at 40.
- Kept: `upra` (`PRIMARY` override for Wrath), primary highest at `minLevel` / 60 / 125 (lead = `upra`, STR for Wrath),
  `uhpm` 1 and `ufoo` 0, tier-2 swap keeps or raises except `ROLE_LOWERED` (unchanged: Fallen INT, Herald INT), tier-1
  swap raises primary and total, tier 2 outgrows tier 1.
- `objedit diffgit . HEAD w3u` must list exactly the 161 sets on 27 heroes (Orc and Man untouched).

In game (autotests):
- `autotest/tests/hero_stats.lua`: `HeroStatsTemplate` becomes the per-hero table (same API `stats(code, tier, level)`,
  so `tier2_rev2_melee` and `tier2_skills_b` follow without edits); `hero_stats_tier1_template` /
  `hero_stats_tier2_template` also check naked armour (`BlzGetUnitArmor` = `udef`), default move speed
  (`GetUnitDefaultMoveSpeed` = `umvs`) and max mana (5 x INT + `umpm`) besides attributes and max HP;
  `hero_stats_tier1_swap` / `hero_stats_tier2_swap` unchanged in logic.
- Expected to move and to re-pin from the table: `tier2_rev2_melee` (Wrath HP at 40 = 1 + 15 x 68 = 1021, Primal Balance
  attack), `tier2_skills_b` (Herald stats), the stat panel captures (numbers only).
- Full suite once: casting tests at a fixed level that do not set mana now see other pools (Berserk 75 at 40, Warlock
  425); fix such a test by setting mana only when the table shows the production rotation still fits.
- `balance.lua` logs: compare TTK / TTD per class before and after; watch the tank time-to-die against a pack
  (Knight EHP at 40 with gear armour 25: +20 %; target 15-20 s, `Restoria ORPG/5 Баланс/Баланс.md`).
- By hand (owner, one session): Berserk at 25 (attack speed felt), Knight / Defender against a Frozen Valley pack,
  Mage vs Enchantress at 40 (HP, mana), Rider speed, Wrath mode switch with one AGI item.

Docs on apply: `systems/heroes.md` "Hero stats" (table, rule, tests), a superseded line at the top of
`design/profession_stats.md`, a Changelog line (player-visible: every class's stats change).

## 5. Open questions for the owner (defaults in bold)

1. Scope: all 29 heroes including the race heroes (Elf 10 / 10 / 10 at speed 270 → 9 / 9 / 9 at 250, Elfie +5 base
   points), or professions only? **All 29**: Elf was 34 VP over, Elfie 20 under; Elf's Nature Strike (`A003`) scales
   with the attribute sum and loses about 8 % at level 5 (sum 39 → 36).
2. Move speed as a stat to spend (1 VP per point): Bard 290 → 280, Rider 280, Herald 270, Damned 270, Druid / Keeper /
   Sniper 265, Berserk / Enchantress / Prophet 260, Knight 240 (Defender 230, Paladin 235 kept). **Yes**; if speed
   should stay a pure race / model trait, set all to 250 and give the points back as base attributes.
3. Rider: speed 280 (30 VP, 7-8 base points) plus keeping the Berserk's attack speed costs it 14 STR at 40 (about -8 %
   on its STR skills). **Keep 280**; alternative 260 and STR base +5.
4. Wrath pays for its `umpm` 60 (24 VP; HP -14 % at 40). **Pay**; alternative: drop `umpm` 60 (its 150-mana ult then
   needs INT or items) and get 6 base points back.
5. Tanks get +3 / +4 base armour (Knight 5, Defender 6): about +20 % EHP with gear. **Apply and measure TTD**; the old
   "cheap armour" problem was item armour (20-80), next to which 3-4 points are small.
6. Order with the parallel "Ребаланс кастеров" (short cooldowns, mana costs): **stats first**, so mana costs are priced
   against the new pools (Warlock / Overlord `umpm` 100, Mage 360, Sorcerer 475 at 40).
