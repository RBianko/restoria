# Boss uniques: one per boss, unique by stats, a named effect each (design, 2026-12-08)

Status: built 2026-12-08 on branch `feat/boss-uniques` (section 7 "As built"), not run in game yet. When written,
nothing in `map/`, `src/`, `tests/` or `autotest/` was changed by this document. Owner's words:
"уникальные предметы должны быть уникальными по статам и в них всегда должны быть какая-то интересная пассивка/активка -
уники должны быть у каждого босса", and on Parry: "оставь parry на щитах и теле только". The owner's summary is the vault
note `Restoria ORPG/1 Обзор/Ресерч уники боссов.md`. Numbers were checked by a scratch script against `tools/item_style.py`
(prices, limits, window) and the map's object data (every normal item's stat lines, icons in use); the icon and model
paths were looked up in the installed game's CASC (`tools/stock_units.py` `Casc`).

## 1. Rules

### 1.1 Unique by stats (checkable)

A unique passes when **at least one** of its stat lines is a signature of one of these two kinds. Both are computed from
the tooltip's stat lines (`item_style.stat_lines`) and the slot kind below, so the lint can check every unique.

**Slot kind** of an item: its `item_style` slot (`Data.slot`), refined for the two mixed slots by `slot_words`:
one-hand = `one-hand physical` (has Damage) / `one-hand magic` (Spell or Heal Power) / `one-hand`; shield slot = `bow`
(has Damage) / `orb` (`slot_words` says orb) / `shield`. Weapons = the four one-hand kinds, `two-hand` and `bow`.

**S1, over the limit:**
- a combat stat (Critical Chance, Critical Damage, Spell Critical Chance, Spell Critical Damage, Casting Speed, Dodge,
  Parry) on an item below level 25 (`NEW_STAT_LEVEL`), or above `limit(stat, level)`;
- Armor above `armor_cap(level)`;
- three or more combat stats on one item (normal items carry at most `MAX_NEW_STATS` = 2).

**S2, off-slot** (a stat on a slot kind where a normal item may not carry it):
- a combat stat outside `NEW_STAT_SLOTS` (with Parry = shield and chest only, the owner's rule of 2026-12-08);
- Damage on anything but a physical weapon (`one-hand physical`, `two-hand`, `bow`);
- Attack Speed on anything but a weapon or gloves;
- Movement Speed on anything but boots;
- Armor, Health or Health Regeneration on a weapon or an orb;
- Mana or Mana Regeneration on a physical weapon.

The S2 classic-stat table is the VP note's "Где можно" column, cut to the stats where today's normal items keep it
(Spell / Heal Power are left out: normal heads and chests carry them at level 20 and 50). It must hold for normal items
too, or a normal item could copy a unique's signature: `item_stat_problems` checks it for every non-unique item. Today
five normal items break it, all below level 25, so they belong to the parallel rebalance of items below 25:
`I012` Paw of Bernaoz (Damage on gloves), `I014` Gladiator's Belt (Damage on a belt), `I01L` (Damage on boots), `I02A`
(Damage on a neck), `I02C` (Movement Speed on a one-hand). The sixth, `I02P` Sting of Amatista, is taken over here.

A **stat no normal item has at all** (the brief's third case) is covered by S2: such a stat is off-slot everywhere.
None of the ten uniques needs it; Block (`blockChance`, `blockAmount`) is the reserve, it has no glossary line or price yet.

### 1.2 A named effect, not a stat in disguise

Every unique has exactly one effect line `[Name] sentence` (and a `Cooldown: N sec.` line for a cooldown), and its code in
`UniqueItems`. The effect changes a decision: whom to hit or heal, when to press a button, where to stand. A line of the
form `[<combat stat>] N%` (`item_style.EFFECT_STAT`) on a unique is an error from now on: that was the Sabre's Parry, a
stat with a name.

Engine rules for every effect: it works only for the player's hero holding the item (`udg_HeroPlayer[pid]`; the pet's
bags give nothing, a pet using an item active does nothing); it ends on drop (`Items.onChanged` clears the holder's
state); nothing is saved (the item is saved by type, cooldowns and windows start fresh after `-load`); state is keyed by
unit and cleared on deindex; a proc that could chain has a per-hero cooldown or cap; a pure rule function pins each one in
`tests/unique_items_test.lua`; no new UI frame (the buff bar's scripted entries and floating numbers are enough).

### 1.3 Budget

`item_style.budget(level, slot, unique)` for uniques: **max(6 x level - 42, 1.1 x (10 + 4 x level))** below level 50, the
budget of level + 5 from 50 (unchanged); two-handers 1.8 x. The floor is the normal budget + 10 %: 6 x level - 42 falls
under the normal budget below level 26 (level 5: -12) and is the larger one from level 34 on, so the five old uniques of
35-45 keep 168 / 180 / 204 / 228. Window as for every item: +-10 % or +-20 VP, whichever is smaller.

| Level | 5 | 10 | 12 | 20 | 27 | 35 | 37 | 41 | 45 | 55 |
|---|---|---|---|---|---|---|---|---|---|---|
| Unique budget | 33 | 55 | 63.8 | 99 | 129.8 | 168 | 180 | 204 | 228 | 250 (450 two-hand) |

Uniques are exempt from the level-25 rule for combat stats, the per-item limits, the slot table and the armor cap (that
is what S1 / S2 use), not from the budget window, 2-4 stat lines, round numbers or the one-unique rule.

## 2. Audit of the seven existing uniques

"Rule 2" is 1.1 against today's lines; "Rule 3" is 1.2.

| Unique | Level, slot | Rule 2 today | Rule 3 | Change |
|---|---|---|---|---|
| `I03W` Seal of the Demoness | 37 ring | fails (Spell Power on a ring is allowed for accessories; Spell Crit 5 % = limit) | pass (Hush: control proc) | +50 Mana → **+10% Casting Speed** (S2: Casting Speed on a ring). 178 VP, unchanged |
| `I03X` Collar of the Hound | 41 neck | fails (Armor on a neck is allowed for accessories) | pass (Call of the Pack: active) | +4 Armor → **+6% Attack Speed** (S2: Attack Speed on a neck). 195 VP, unchanged |
| `I03Y` Frostrage, Axe of Balar | 45 one-hand | fails | pass (Frostbite: kiting slow) | +5% Attack Speed → **+3 Armor** (S2: Armor on a weapon). 230 → 225 VP (208-248) |
| `I520` Heartwood of Grif | 55 orb | **pass** (Health on an orb, S2) | pass (Living Sap) | none |
| `I521` Ring of the Withered Grove | 55 ring | fails | pass (Barkskin) | +8 Health Regeneration → **+8% Dodge** (S1: limit 7; S2: Dodge on a ring). 230 VP, unchanged |
| `I522` Rootrender, Grif's Splinter | 55 two-hand | fails (Crit Chance 7 % = limit) | pass (Splinter) | +7% → **+9% Critical Chance** (S1). 436 → 452 VP (430-470) |
| `I597` Cospar's Gilded Sabre | 35 one-hand | fails | **fails** (`[Parry] 10%` is a stat; Parry is no longer allowed on weapons) | stats and effect redesigned, section 3.6 |

Hush and Frostbite pass as they are: one is a control proc on enemy casters, the other a slow that wins kiting; neither
adds damage or defense by itself. Hush does little on scripted bosses (their skills are not engine spells); that is
accepted.

## 3. The ten bosses

Order by level. "VP" is the price of each stat line (`item_style.PRICES`); the effect is outside the budget and its
VP-equivalent is an estimate (Attack Speed / Spell Power 10 VP per 1 % as the yardstick).

Coverage (owner's archetypes, `item_refactor.md` section 1): levels up to 30 - physical STR (Vulfern), tank (Bernaoz),
healer (Taro'zulag), physical AGI (Amatista), caster (Noaru); levels 35-55 - physical STR (Cospar, Balar, Grif's
Rootrender), caster (Askara), physical AGI (Cronk), healer and tank (Grif).

| Boss | Lvl | Unique | Id | Slot | For | Effect |
|---|---|---|---|---|---|---|
| Vulfern | 5 | Fang of the Predator | new | neck | physical STR | Go for the Throat (passive) |
| Bernaoz | 10 | Bernaoz's Ancient Hide | new | chest | tank | Ancient Roar (active) |
| Taro'zulag | 12 | Taro'zulag's Voodoo Fetish | new | shield slot (orb) | healer | Bloodlust (passive) |
| Amatista | 20 | Sting of Amatista | `I02P` taken over | neck | physical AGI | Queen's Web (active) |
| Noaru | 27 | Noaru's Singing Orb | new | shield slot (orb) | caster | Arcane Step (active) |
| Cospar | 35 | Cospar's Gilded Sabre | `I597` | one-hand | physical STR, sword-and-board tank | Duel (active) |
| Askara | 37 | Seal of the Demoness | `I03W` | ring | caster | Hush (kept) |
| Cronk | 41 | Collar of the Hound | `I03X` | neck | physical AGI | Call of the Pack (kept) |
| Balar | 45 | Frostrage, Axe of Balar | `I03Y` | one-hand | physical STR | Frostbite (kept) |
| Grif | 55 | Heartwood / Withered Grove / Rootrender | `I520` `I521` `I522` | orb / ring / two-hand | healer / tank / STR | Living Sap / Barkskin / Splinter (kept) |

### 3.1 Vulfern (level 5): Fang of the Predator

Boss: "Wolfern, Predator", a wolf that berserks when hit and jumps to a random attacker; drops the Berserk book. Theme:
the predator finishes the weak.

- **Item**: new, `Fang of the Predator (5th level)`, level 5, neck, physical STR (Orc and Man before the profession,
  then Berserk, Battle Druid; Rider, Soul Warden, Fallen), gold 800.
- **Stats**: +4 Strength (16), +2% Critical Chance (16) = **32 VP** (budget 33, window 29.7-36.3). Signature: S1 (Critical
  Chance below level 25).
- **Effect "Go for the Throat"** (passive): an auto attack of the holder on an enemy below 25 % of its max HP is a sure
  crit at the hero's crit multiplier (1.5 + Critical Damage). Bosses included (the end of a fight).
  - Hook: `Damage.critIf(predicate)`; predicate: `event.isAttack`, the source is the player's hero holding the Fang, the
    target is an enemy and not a structure, `UniqueItems.throatCrit(GetWidgetLife(target), BlzGetUnitMaxHP(target))`
    (life before the hit). No cooldown: a crit starts nothing else.
  - Numbers: `UniqueItems.THROAT = {below = 0.25}`.
  - Seen: the gold crit number the printer already draws; nothing else.
  - Pure: `UniqueItems.throatCrit(life, maxLife) -> boolean` = `maxLife > 0 and life < maxLife * THROAT.below`.
  - Worth: the last quarter of every kill at x1.5, about +9 % attack damage on what you finish; +18 % for a Berserk with
    Rage Strike 5 (x2.5). 40-90 VP-equivalent for STR melee at levels 5-20; it fades against level 25+ necks (130 VP of
    stats), so it is a sidegrade by 25.
- **Tooltip**: `Neck` / `Unique` / `[Stats]` / `+4 Strength` / `+2% Critical Chance` /
  `[Go for the Throat] Your attacks on enemies below 25% health always crit.`
- **Drop**: Vulfern row, new group `unique` chance 12, `{"<Fang>"}`.
- **Icons**: `ReplaceableTextures\CommandButtons\BTNNecklace.blp`, `BTNDireWolf.blp`.

### 3.2 Bernaoz (level 10): Bernaoz's Ancient Hide

Boss: "Bernaoz, Ancient Beast"; when hit it berserks, and its Berserk gives it a Vampiric Aura for 9 s. Theme: rage that
feeds on blows.

- **Item**: new, `Bernaoz's Ancient Hide (10th level)`, level 10, chest (`Breast`), tank (Knight; Defender, Paladin),
  gold 1100.
- **Stats**: +2 Armor (30), +50 Health (15), +3% Parry (15) = **60 VP** (budget 55, window 49.5-60.5). Signature: S1
  (Parry below level 25). Armor 2 is under the level-10 cap of 4.
- **Effect "Ancient Roar"** (active, no target, cooldown 30 s):
  - On use: `RoarCaster.mdl` on the hero; every enemy within 450 that is not a boss, not a structure and belongs to a
    computer player is ordered to attack the hero (`IssueTargetOrder(u, "attack", hero)`; a plain order, the creep AI may
    switch later). For 8 s every enemy **attack** that hits the hero (`Damage.onAfter`, `isAttack`, target = hero,
    amount > 0) heals the hero 2 % of max HP (`Heal.apply(hero, hero, x, Heal.NO_CRIT)`), at most 10 heals per roar
    (20 % max HP). Avoided attacks raise no `onAfter`, so they heal nothing.
  - Hooks: `Spells.register(<roar ability>)`, `Damage.onAfter`, `Items.onChanged` (drop ends the roar and its bar
    entry), deindex.
  - Numbers: `UniqueItems.ROAR = {radius = 450, seconds = 8, share = 0.02, cap = 10, cooldown = 30}`.
  - Seen: `Abilities\Spells\NightElf\BattleRoar\RoarCaster.mdl` at the cast, `Abilities\Spells\Undead\VampiricAura\VampiricAuraTarget.mdl`
    on the hero per heal, the green heal numbers, buff bar entry `bernaoz_roar` "Ancient Roar" (`BTNBattleRoar`, "Enemy
    attacks that hit you heal you.", 8 s, a buff) shown at the cast, hidden at the end.
  - Pure: `UniqueItems.roarStart(state, hero, now) -> boolean` (false while `now < readyAt`; else sets
    `{untilT = now + seconds, heals = 0, readyAt = now + cooldown}`); `UniqueItems.roarHeal(state, hero, now, maxLife) ->
    number` (`share x maxLife` while `now < untilT` and `heals < cap`, counting the heal; else 0).
  - Worth: up to 20 % max HP per 30 s (about 4 HP/s on a 600 HP knight, 20 VP-equivalent) plus the taunt: a level-10
    tank's first way to pull a pack off the healer.
- **Tooltip**: `Breast` / `Unique` / `[Stats]` / `+2 Armor` / `+50 Health` / `+3% Parry` /
  `[Ancient Roar] Taunts nearby enemies (not bosses). For 8 sec every enemy attack that hits you heals you for 2% of max HP, up to 10 times.` /
  `Cooldown: 30 sec.`
- **Drop**: Bernaoz row, `unique` chance 12.
- **Icons**: `BTNImprovedReinforcedHides.blp`, `BTNLeatherUpgradeThree.blp`. Ability button `BTNBattleRoar.blp`.

### 3.3 Taro'zulag (level 12): Taro'zulag's Voodoo Fetish

Boss: "Taro'zulag, The Forest Hunter", a troll with autocast Bloodlust who calls troll berserkers and shamans. Theme: the
shaman's blessing goes to whoever the healer chooses.

- **Item**: new, `Taro'zulag's Voodoo Fetish (12th level)`, level 12, shield slot (`Left Hand`, an orb), healer
  (Enchantress, Druid; Prophet, Keeper, Warcrafter), gold 1200.
- **Stats**: +5% Heal Power (50), +2% Spell Critical Chance (12) = **62 VP** (budget 63.8, window 57.4-70.2). Signature:
  S1 (Spell Critical Chance below level 25). No bonus ability: both stats are an `item_stats.lua` row.
- **Effect "Bloodlust"** (passive):
  - Trigger: `Heal.onApplied(source, target, healed)`: the source is the player's hero holding the Fetish, `healed > 0`,
    the target is another player's hero (`udg_HeroPlayer` of its owner, not the source), alive.
  - Effect: the target gets +10 % attack speed for 5 s. One Bloodlust per holder: healing a different ally moves it (the
    previous ally's Bloodlust ends at once unless another holder's Bloodlust is on him); healing the same ally restarts
    the 5 s. Two holders on one ally do not stack (one key per target).
  - Applied as `UnitDeltas.set(target, "taro_bloodlust", "attackCooldown", UniqueItems.bloodlustDelta(UnitDeltas.base(target,
    "attackCooldown")))`, set back to 0 by a per-target timer (`BlzGetUnitAttackCooldown` returns the base cooldown, so the
    delta is computed from the base each time; a profession swap makes a new unit).
  - Hooks: `Heal.onApplied`, timers, deindex (target or holder).
  - Numbers: `UniqueItems.BLOODLUST = {speed = 0.10, seconds = 5}`.
  - Seen: `Abilities\Spells\Orc\Bloodlust\BloodlustTarget.mdl` on the target's `hand left` and `hand right` (as Balar's
    enrage) for the duration; buff bar entry `taro_bloodlust` "Bloodlust" (`BTNBloodLust`, "Attack speed increased by
    10%.", 5 s, a buff) on the target, refreshed with `BuffBar.refresh(..., {duration = 5})`.
  - Pure: `UniqueItems.bloodlustDelta(baseCooldown) -> number` = `baseCooldown / (1 + speed) - baseCooldown` (negative);
    `UniqueItems.bloodlustMove(state, holder, target) -> previous | nil` (records the holder's target and returns the
    previous one when it differs).
  - Worth: nothing for the healer himself; +10 % attack speed on one physical ally at 60-80 % uptime, 60-80
    VP-equivalent on that ally. The decision: top the tank, or keep the damage dealer blessed.
  - Only heals through `Heal.apply` count (every profession heal of the map, `game_systems.md` "Spell / heal power");
    Living Sap ticks have no source and never count.
- **Tooltip**: `Left Hand` / `Unique` / `[Stats]` / `+5% Heal Power` / `+2% Spell Critical Chance` /
  `[Bloodlust] Your heals on another hero give it +10% attack speed for 5 sec. One ally at a time.`
- **Drop**: Taro'zulag row, `unique` chance 12 (beside his `trophies` key group).
- **Icons**: `BTNBigBadVoodooSpell.blp`, `BTNBloodLust.blp`.

### 3.4 Amatista (level 20): Sting of Amatista (`I02P`, taken over)

Boss: "Amatista, Black Queen", a spider who webs (ensnares) players, poisons the arena and marks a target. Theme: web
and sting.

Why `I02P`: it is Amatista's own item, today a level-15 neck with Damage (off-slot for a normal neck) and 105 VP
against a 77 budget, with a "-75 Health" line no rule prices. As a unique it keeps its name, icon and gold slot, its
Damage line becomes legal (uniques are exempt), and it leaves the normal pool. **`I02P` is removed from the normal
rebalance of items below 25.** Not taken: `I013` Amulet of Noaru and `I007` Cloak of Noaru (Noaru carries both for his
own stats, and `I013` is Druid-only, `HERO_ONLY_ITEMS`), `I012` Paw of Bernaoz (stays a normal glove; its Damage line is
the normal pass's). They stay with the normal pass.

- **Item**: `Sting of Amatista (20th level)`, level 15 → **20**, neck, physical AGI (Archer; Sniper, Herald), gold 0 →
  **1300**, icon kept (`BTNEnvenomedSpear`). Leaves Amatista's gear slot.
- **Stats**: +10 Damage (30), +12 Agility (48), +3% Critical Chance (24) = **102 VP** (budget 99, window 89.1-108.9).
  Signatures: S1 (Critical Chance below 25), S2 (Damage on a neck). "-75 Health" goes.
- **Effect "Queen's Web"** (active, enemy unit target, range 600, cooldown 20 s):
  - On use: the target is webbed for 3 s: a non-boss target cannot move (prop window 0 through the existing
    `UniqueItems` root helper of Splinter, counted per unit, restored to `GetUnitDefaultPropWindow`; it still attacks
    what is in range), and the holder's **attacks** on it deal +20 % (`Damage.onBefore`, `isAttack`, source = holder).
    A boss is not rooted but takes the +20 %.
  - Hooks: `Spells.register(<web ability>)`, `Damage.onBefore`, deindex (holder or target).
  - Numbers: `UniqueItems.WEB = {range = 600, seconds = 3, bonus = 0.20, cooldown = 20}`.
  - Seen: `Abilities\Spells\Undead\Web\WebTarget.mdl` on the target's origin for 3 s.
  - Pure: `UniqueItems.webOn(webs, source, target, now)` (records `{owner, untilT}` per target);
    `UniqueItems.webFactor(webs, source, target, now) -> number` (1 + bonus when the target's web is the source's and
    `now < untilT`, else 1).
  - Worth: +20 % on one target 3 s in 20, about +3 % attack damage (30 VP-equivalent), plus a 3 s root: an archer
    kites a melee creep or peels it off the healer.
- **Tooltip**: `Neck` / `Unique` / `[Stats]` / `+10 Damage` / `+12 Agility` / `+3% Critical Chance` /
  `[Queen's Web] Webs target enemy for 3 sec: it cannot move (bosses can) and takes 20% more damage from your attacks.` /
  `Cooldown: 20 sec.`
- **Drop**: Amatista row, `unique` chance 12; gear slot loses `{"I02P", 15}` (5 entries left: I02I 25, I01E, I024,
  I026, I02N 15 each).
- **Icons**: kept `BTNEnvenomedSpear` (no new icon). Ability button `BTNWeb.blp`.
- Old copies: a saved `I02P` loads as the level-20 unique (hero level 20 to equip; a second unique is refused by the
  one-unique rule). Accepted.

### 3.5 Noaru (level 27): Noaru's Singing Orb

Boss: "Noaru, Arcane Singer": blinks to a corner every 22 s leaving a Sphere of the Spirit, calls Starfall. Theme: the
singer who steps away and strikes.

- **Item**: new, `Noaru's Singing Orb (27th level)`, level 27, shield slot (`Left Hand`, an orb), caster (Mage, Warlock,
  Shaman, Druid, Cursed; Sorcerer, Overlord, Seer, Damned), gold 3000.
- **Stats**: +7% Spell Power (70), +6 Intelligence (24), +12% Casting Speed (24), +1 Mana Regeneration (15) = **133 VP**
  (budget 129.8, window 116.8-142.8). Signatures: S1 (Casting Speed 12 above the level-27 limit 10), S2 (Casting Speed
  on an orb).
- **Effect "Arcane Step"** (active, point target, range 500, cooldown 25 s):
  - On use: the hero dashes to the point (clamped to 500) with `Dash.move(hero, x, y, {duration = 0.25})`; the dash stops
    before unwalkable ground, closed gates and pathing blockers (`Dash.walkable`), so it never skips the East Gate or an
    arena wall. On landing, for 2.5 s every **skill hit** of the hero (a `Damage.deal` hit without `NO_CRIT`, physical or
    magic) is a sure crit (`Damage.critIf`). A `Cast` skill in progress is interrupted by the dash (`moved`): step first,
    then cast.
  - Hooks: `Spells.register(<step ability>)` (target point from the handler), `Dash.move` `onLand`, `Damage.critIf`.
  - Numbers: `UniqueItems.STEP = {range = 500, dash = 0.25, window = 2.5, cooldown = 25}`.
  - Seen: `Abilities\Spells\NightElf\Blink\BlinkCaster.mdl` at the start, `Abilities\Spells\NightElf\Blink\BlinkTarget.mdl`
    at the landing, buff bar entry `noaru_step` "Arcane Step" (`BTNBlink`, "Your skills always crit.", 2.5 s, a buff),
    gold crit numbers.
  - Pure: `UniqueItems.stepPoint(x0, y0, x, y, range) -> x, y` (clamps to range); `UniqueItems.stepCrit(state, hero, now)
    -> boolean` (`now < state[hero]`).
  - Worth: about one skill in eight crits for sure, +5-6 % skill damage (50-60 VP-equivalent) for a caster who steps on
    cooldown, plus 500 of repositioning out of a boss telegraph. Engine spell damage (stock abilities) never crits, as
    everywhere in the map.
- **Tooltip**: `Left Hand` / `Unique` / `[Stats]` / `+7% Spell Power` / `+6 Intelligence` / `+12% Casting Speed` /
  `+1 Mana Regeneration` / `[Arcane Step] Dash to a point up to 500 away. For 2.5 sec after landing your skills always crit.` /
  `Cooldown: 25 sec.`
- **Drop**: Noaru row, `unique` chance 12.
- **Icons**: `BTNEnchantedGemstone.blp`, `BTNWisp.blp` (Noaru's spheres). Ability button `BTNBlink.blp`.

### 3.6 Cospar (level 35): Cospar's Gilded Sabre (`I597`, redesigned)

Boss: "Cospar, Bandits Lord": Command Aura, Inner Fire, Powder Charges that daze and expose him, ambush shooters,
Shockwave. Theme for the Sabre: the bandit lord's duel. Kept: name, `I597`, level 35, one-hand, icon
`BTNBladeoftheCrimsonHeart`, gold 4000, Cospar's `unique` 12 % row, save number 203.

- **Stats**: +30 Damage (90), +12 Strength → **+10 Strength** (40), +3% Attack Speed → **+6% Critical Chance** (48) =
  **178 VP** (budget 168, window 151.2-184.8). Signature: S1 (Critical Chance 6 above the level-35 limit 5). The Parry row
  goes (owner: Parry only on shields and chests); `item_stats.lua` row `I597` = `{critChance = 0.06}`.
- **Effect "Duel"** (active, enemy unit target, range 600, cooldown 30 s), for STR melee and for sword-and-board tanks
  (Rider, Fallen; Knight, Defender, Paladin with a shield):
  - On use: a duel with the target for 8 s. The holder deals +20 % damage to it (attacks and skills, `Damage.onBefore`,
    source = holder, target = opponent) and takes 20 % less from it (`Damage.onBefore`, source = opponent, target = holder).
    A non-boss opponent is ordered to attack the holder. The duel ends early when the holder's **attack** hits another
    enemy (`Damage.onAfter`, `isAttack`; area skills do not end it), when either dies, and when the Sabre is dropped.
  - Hooks: `Spells.register(<duel ability>)`, `Damage.onBefore`, `Damage.onAfter`, `Items.onChanged`, deindex.
  - Numbers: `UniqueItems.DUEL = {range = 600, seconds = 8, dealt = 0.20, taken = 0.20, cooldown = 30}`.
  - Seen: `Abilities\Spells\Human\InnerFire\InnerFireTarget.mdl` on the holder's overhead and
    `Abilities\Spells\Undead\Cripple\CrippleTarget.mdl` on the opponent for the duel; buff bar entry `cospar_duel` "Duel"
    (`BTNBladeoftheCrimsonHeart`, "You deal 20% more damage to your opponent and take 20% less from it.", 8 s, a buff).
  - Pure: `UniqueItems.duelStart(duels, hero, target, now) -> boolean` (false on cooldown);
    `UniqueItems.duelFactor(duels, source, target, now) -> number` (1 + dealt for holder → opponent, 1 - taken for
    opponent → holder, else 1); `UniqueItems.duelBroken(duels, hero, attacked, now) -> boolean` (an attack on a unit other
    than the opponent while the duel runs).
  - Worth: averaged over the cooldown +5 % damage and 5 % less damage from one enemy, 40-50 VP-equivalent in single-target
    fights; a tank uses it as a 30 s defensive cooldown against the boss, a duelist as a burst window that forbids
    switching targets.
- **Tooltip**: `Weapons` / `Unique` / `[Stats]` / `+30 Damage` / `+10 Strength` / `+6% Critical Chance` /
  `[Duel] Challenge target enemy for 8 sec: you deal 20% more damage to it and take 20% less from it. Attacking another target ends the duel. Non-boss enemies are taunted.` /
  `Cooldown: 30 sec.`

### 3.7 Askara (37), Cronk (41), Balar (45), Grif (55): kept effects, stat fixes

Effects as built (`game_systems.md` "Equipment", `systems/unique_items.lua`); the stat change of section 2 only.

| Item | New stat line | VP | Tooltip effect lines |
|---|---|---|---|
| `I03W` Seal of the Demoness | +8% Spell Power, +12 Intelligence, +5% Spell Critical Chance, **+10% Casting Speed** | 178 | kept (Hush, Cooldown: 8 sec.) |
| `I03X` Collar of the Hound | +15 Agility, +250 Health, **+6% Attack Speed** | 195 | kept (Call of the Pack, Cooldown: 90 sec.) |
| `I03Y` Frostrage, Axe of Balar | +40 Damage, +15 Strength, **+3 Armor** | 225 | kept (Frostbite) |
| `I520` Heartwood of Grif | unchanged | 232 | kept |
| `I521` Ring of the Withered Grove | +10 All Stats, +300 Health, **+8% Dodge** | 230 | kept (Barkskin, Cooldown: 60 sec.) |
| `I522` Rootrender, Grif's Splinter | +80 Damage, +20 Strength, **+9% Critical Chance**, +30% Critical Damage | 452 | kept (Splinter) |

Classes: Seal caster; Collar physical AGI (wolves plus attack speed instead of armor); Frostrage STR melee (a frozen
berserker's armor instead of speed); Grove ring tank (Dodge instead of regeneration, Barkskin keeps the healing theme).

## 4. Drops, gold, icons

| Boss row | New group | Chance |
|---|---|---|
| `vulfern` | `{name = "unique", chance = 12, items = {"<Fang>"}}` | 12 % |
| `bernaoz` | `{name = "unique", chance = 12, items = {"<Hide>"}}` | 12 % |
| `taro` | `{name = "unique", chance = 12, items = {"<Fetish>"}}` | 12 % |
| `amatista` | `{name = "unique", chance = 12, items = {"I02P"}}` (and `I02P` out of the gear slot) | 12 % |
| `noaru` | `{name = "unique", chance = 12, items = {"<Orb>"}}` | 12 % |

Not scaled by participants, like the existing groups (Cospar, Askara, Cronk 12; Balar 10; Grif 28 over three). 12 % on
a 240 s respawn is one unique in about 8 kills. Owner 2026-12-09: every unique group x0.8 (12 -> 9.6, Balar 8, Grif 22.4).

Gold, about 1.6 x the normal items of the level (the 35-45 uniques are 4000 against 2500-3200): Fang 800 (level 5
normal 200-550), Hide 1100 (level 10: 350-820), Fetish 1200, Sting 1300 (level 20: 200-820), Orb 3000 (level 25:
1650-1750, level 30: 2200).

Icons: every candidate exists in the game's CASC (`war3.w3mod`) and no item of the map uses it (custom `iico` fields and
the stock icons of the bases the map leaves unset: `BTNOrcMeleeUpOne`, `BTNStone`, `BTNUsedSoulGem`, `BTNOrbOfDarkness`,
`BTNLesserInvulneralbility`, `BTNPriestAdept`, `BTNBelt`, `BTNMoonKey`, `BTNChestOfGold`, `BTNRune`, `BTNClawsOfAttack`).
First candidate first: Fang `BTNNecklace` / `BTNDireWolf`; Hide `BTNImprovedReinforcedHides` / `BTNLeatherUpgradeThree`;
Fetish `BTNBigBadVoodooSpell` / `BTNBloodLust`; Orb `BTNEnchantedGemstone` / `BTNWisp`. All under
`ReplaceableTextures\CommandButtons\`. Default item model for all.

## 5. Implementer notes

### 5.1 Object data (`objedit`, ops files; rawcodes and save numbers by the orchestrator)

- New items: base `stwa` like every unique, copied with `like` from an item of the same slot class: neck from `I03X`
  (PowerUp, `ilev` 2), chest from `I00J` (Permanent, `ilev` 1), orb from `I520` (Charged, `ilev` 2). Set `unam` / `utip`
  with the level suffix and the legendary colour (`item_style.py quality` and `names` fix both), `ihtp` = level, `igol`,
  `iico`, `ides` / `utub` = the tooltip lines above joined by `|n`, `iabi` = the bonus abilities (+ the active).
- Bonus abilities: reuse existing ones with the exact value where the map has them (`tests/cospar_sabre_test.py` shows the
  pattern: `AItc` Damage, `AIx4` attributes, `AId5` armor, `AIl1` health, `AIsx` attack speed, `AIrm`-style mana
  regeneration); a new Damage ability goes into `attackBonusAbilities` (`core/stats.lua`). Combat stats, Spell / Heal Power
  and Casting Speed are `item_stats.lua` rows, no ability.
- Changed items: `I597` drops `A060` (+3 % attack speed) and the +12 Strength ability for a +10 Strength one, gets the
  Duel active; `I03W` loses its +50 Mana ability; `I03X` loses its +4 Armor ability and gets a +6 % `AIsx` copy; `I03Y`
  loses its +5 % attack speed ability and gets a +3 armor `AId5` one; `I521` loses its +8 HP/s ability; `I02P` gets level,
  name, gold, tooltip and abilities (+10 Damage, +12 Agility, Web active; the old -75 Health ability goes).
- Four item actives (Roar no target, Web unit target, Step point target, Duel unit target): copies of `ANcl` (Channel) as
  the map's skills use it: `Ncl1` 0, `Ncl2` target type, `Ncl3` 1 (visible), `Ncl5` 0, `Ncl6` an order id no hero skill or
  other item ability uses, `acat` / `atat` / `aeat` empty (no Death Pact spiral, `heroes.md`), mana 0, cooldown and range
  as above, enemy ground and air targets, not structures, icon and tooltip. On the item: `iusa` 1 and `icid` = its own
  ability, as Collar's `A06J`: copies of one base otherwise share one item cooldown group (`libs.md`, the `AIh1` fact).
- Script cooldown mirror: each active keeps `readyAt[hero]`; a cast before it does nothing and calls
  `BlzStartUnitAbilityCooldown(hero, ability, readyAt - now)`, so dropping the item, handing it to the pet and back never
  skips a cooldown. A pet's cast does nothing.

### 5.2 Code (`src/systems/unique_items.lua`, `items.lua`, `item_stats.lua`, `drops.lua`, `save_load.lua`)

- `UniqueItems`: codes and the tables `THROAT`, `ROAR`, `BLOODLUST`, `WEB`, `STEP`, `DUEL`; the pure functions named in
  section 3; handlers registered in `UniqueItems.init()`; deindex clears every new state table.
- `UNIQUE_ITEMS` (`items.lua`): append the four new codes and `I02P` (12 in all).
- `item_stats.lua` rows: Fang `{critChance = 0.02}`, Hide `{parry = 0.03}`, Fetish `{healPower = 0.05, spellCritChance =
  0.02}`, `I02P` `{critChance = 0.03}`, Orb `{spellPower = 0.07, castingSpeed = 0.12}`, `I597` `{critChance = 0.06}`,
  `I03W` `{spellPower = 0.08, spellCritChance = 0.05, castingSpeed = 0.10}`, `I521` `{dodge = 0.08}`, `I522`
  `{critChance = 0.09, critDamage = 0.30}`.
- `drops.lua`: the five `unique` groups of section 4, `I02P` out of Amatista's gear slot.
- `SaveLoad.ITEM_TYPES`: append the four new items at the end (`I02P` is already there).

### 5.3 `tools/item_style.py`

- `budget()`: the unique floor of 1.3.
- `NEW_STAT_SLOTS["Parry"] = {"shield", "chest"}` (the owner's Parry rule; it also flags normal heads, belts and weapons,
  see decisions).
- `unique_signature(level, slot, lines) -> [reasons]` with S1 and S2 of 1.1 (slot kind from `slot_words`) and the S2
  classic table as a constant next to `NEW_STAT_SLOTS`.
- `item_stat_problems` for a unique: skip the level-25, limit, slot, armor-cap and two-combat-stat checks; require a
  non-empty `unique_signature`, exactly one `[Name] text` effect line, and no `EFFECT_STAT` line. For a normal item: add
  the S2 classic table check.

### 5.4 Tests

- `tests/unique_items_test.lua`: one block per pure function (the inputs and outputs of section 3) and the number tables:
  throat at 24.9 / 25 / 0 max life; roar start, cooldown, 10-heal cap, expiry; bloodlust delta for 2.2 s, move between
  two allies; web factor for owner, other holder, expiry; step clamp at 500 and inside; step window edges; duel start and
  cooldown, both factors, a third unit's factor 1, broken by another target.
- `tests/boss_uniques_test.py` (replaces `tests/cospar_sabre_test.py`): for each of the 12 uniques the tooltip, the
  abilities' values, the `item_stats.lua` row, VP inside the unique window, a non-empty `unique_signature`, one effect line,
  gold, level, icon unused elsewhere; every boss row has a `unique` group; every unique is in `UNIQUE_ITEMS` and
  `ITEM_TYPES`.
- `tests/drops_test.lua` `BOSS_TABLE`: the five new groups and Amatista's gear slot; re-check kinds per kill (mean 5-7 at
  3 participants) and the gold per kill table in `design/boss_loot.md`.
- `tests/item_rules_test.py` / lint: the new unique rules over all equipment.
- Autotests (`autotest/tests/boss_uniques.lua`, prefix `bu_`, in the style of `fv_items.lua`): `bu_fang_throat` (crit
  with `CombatStats.random` forced to 1 on a footman at 20 % life, none at 30 %); `bu_hide_roar` (use the item among 3
  footmen: they attack the hero, hits heal 2 %, at most 10, a boss stand-in not ordered, cooldown held across a
  drop-and-pickup); `bu_fetish_bloodlust` (a heal on a second player's hero lowers its attack cooldown by the delta and
  puts the bar entry, a heal on a third moves it; if the harness cannot field a second player's hero, drive the apply
  helper on a second hero unit and leave the rule to the plain test); `bu_sting_web` (footman rooted 3 s, hero attacks
  +20 %, a boss stand-in not rooted); `bu_orb_step` (hero moves to the point, stops before a closed gate, a magic
  `Damage.deal` crits inside 2.5 s and not after); `bu_sabre_duel` (x1.2 dealt, x0.8 taken, ended by an attack on another
  footman and by the drop); `bu_unique_rows` (each of the ten rows drops its unique at random 0); `bu_save_load` (the four
  new items and `I02P` survive `-save` / `-load`).
- Existing tests to update: `fv_items.lua` item table (Seal, Collar, Frostrage lines), `deadly_way_items.lua` and
  `tests/deadly_way_items_test.lua` (Grove ring, Rootrender), `bandit_sets.lua` `bs_cospar_sabre_*` (no Parry:
  `bs_cospar_sabre_evasion` becomes the Duel test), `autotest/tests/stat_panel.lua` (uses `I597`'s +3 % attack speed in the
  geared interval measurement: swap in another `AIsx` item), `tests/items_test.lua`, `tests/item_refactor_test.py`
  (`kept` lists `I597`), `tests/save_items_test.py`.
- Docs: `game_systems.md` "Equipment" (unique list and effects), "Combat stats" (Sources: the Sabre's parry goes), "Item
  Value Points" (unique budget, rules 1.1 / 1.2), "Drops" table; `systems/bosses.md` loot lines; then
  `tools/vault_export.py`.

## 6. Decisions made (owner away)

1. "Unique by stats" = S1 or S2 of 1.1, a rule over the stat lines, not "no normal item happens to have it today": a
   pair that is merely absent today (Spell Power on a ring, Armor on a neck) would turn the unique ordinary the day a
   normal item gets it, so Seal and Collar change a line too.
2. The unique budget floor below level 34: the normal budget + 10 %.
3. Only `I02P` is taken over. `I013` / `I007` / `I012` stay normal items for the parallel pass.
4. The Parry rule binds uniques too: no Parry on a unique weapon; the Sabre's Parry and its stat-effect line go.
5. The low half covers STR, tank, healer, AGI, caster once each, matched to the boss kits; the high half already does.
6. Five new `unique` groups at 12 %, unscaled; gold at about 1.6 x the level's normal items.
7. Taunts and roots never touch bosses (`Boss.isBoss`); damage bonuses against bosses stay.
8. Item actives are `ANcl` copies with their own cooldown group and a script cooldown mirror.
9. Hush and Frostbite pass the effect rule as they are.
10. Outside this design, for the orchestrator: with Parry allowed only on shields and chests, these normal items carry it
    on another slot: heads `I039` (35), `I590` (30), `I500` (45); belts `I03P` (40), `I512` (50); weapons `I502` (45),
    `I501` (45). The Gravewatch Bulwark 3-piece `parry` 0.05 is a set bonus, not a slot.

## 7. As built (2026-12-08)

Everything above is built; where the build differs or the design left a choice, this is what was done.

- **Rawcodes and orders.** Abilities: `A3U0` Duel (unit, order `devour`), `A3U1` `AIx4` +4 Strength (Fang), `A3U2` `AItc`
  +10 Damage (Sting, in `attackBonusAbilities`; the map's other +10 Damage `A595` is the Highwayman's set ability),
  `A3U3` `AIx4` +6 Intelligence (Orb), `A3U4` Ancient Roar (no target, `stampede`), `A3U5` Queen's Web (unit, `web`),
  `A3U6` Arcane Step (point, `volcano`). The four orders are real order strings no ability of the map used, and no stock
  ability they belong to is in the map. Items `I598` `I599` `I59A` `I59B`, save numbers 204-207. No buff object: every
  bar entry is scripted, so `B3U0`-`B3U7` and a `w3h` ops file were not needed. Ops: `tools/objops/feat-boss-uniques_w3a.json`
  then `_w3t.json`; replayed on the base binaries they give the committed ones byte for byte.
- **Reused bonus abilities.** Hide `A066` (+2 Armor) and `A00K` (+50 Health); Sting `A06F` (+12 Agility); Orb `A077`
  (+1 Mana Regeneration); Sabre `A5I1` (+10 Strength) in place of `A05W`; Collar `A06E` (+6 % Attack Speed) in place of
  `A06I`; Frostrage `A00Z` (+3 Armor) in place of `A02I`. The Fetish's `iabi` is empty (the `stwa` base's `AItj` would add
  damage). `A046` (the Sting's -75 Health) is on no item now.
- **Item class.** The class is set by the slot table (neck PowerUp 2, chest Permanent 1, orb Charged 2, one-hand Charged 1),
  so it could not be chosen for the active. The `stwa` base has no charges and is not perishable, so a use consumes nothing
  in any class. Copies: Fang `like` `I03X` with its `iusa` / `icid` deleted, Hide `like` `I00J`, orbs `like` `I520`.
- **Commits.** The lint rules and the old uniques' fixes went into one commit with the Sabre's Duel: the new lint fails the
  Sabre's `[Parry]` line and the old lint fails the fixed lines (Grove ring 8 % Dodge, Rootrender 9 %), so neither commit
  is green alone. The Sting moved to its `unique` group in the items commit for the same reason (a unique in a gear slot
  fails `tests/item_rules_test.py`); the four new groups are their own commit.
- **Lint.** `item_style.NEW_STAT_SLOTS["Parry"]` is unchanged (the next package moves Parry off normal heads, belts and
  weapons); the signature uses its own `SIGNATURE_STAT_SLOTS` with Parry on shields and chests, and the unique check
  refuses Parry on a unique weapon. The S2 classic check on normal items runs from level 25: below it the five normal items
  of section 1.1 still break it.
- **Taunts.** Roar and Duel re-issue the attack order every second (`ROAR.step`, `DUEL.step` = 1), the Defender's way: the
  roar for its 8 s window, the duel while it runs. "Belongs to a computer player" became "is not a hero and not a human
  player's unit" (Neutral Hostile is not a computer player); the Web root uses the same test.
- **Ancient Roar.** The heal runs 0 s after the hit lands (inside the damage event the hero's life is still the pre-hit
  value, so a hero at full life would be healed for nothing); the cap counts at the hit.
- **Queen's Web.** The +20 % needs the holder to still hold the Sting; a root already on is not cut short by a drop (at most
  3 s).
- **Bloodlust.** The target must be a player's hero (`udg_HeroPlayer` of its owner), not the healer. Dropping the Fetish
  ends the holder's Bloodlust (as a move would).
- **Arcane Step.** The 2.5 s window starts only if the hero still holds the Orb when he lands; the crit needs the Orb too.
- **Cooldown mirror.** Besides the refused cast, every inventory change of the hero sets each held active's engine cooldown
  to the script's (`Items.onChanged` now passes the leaving item), and a use by any other unit clears that unit's engine
  cooldown, so a pet's click never puts the item on cooldown.
- **Tests.** `tests/item_refactor_test.py` drops `I03W` and `I522` from the item refactor's catalogue (their lines changed
  here; `autotest/tests/item_refactor.lua` rows follow the map). `bs_cospar_sabre_evasion` became `bs_cospar_sabre_duel`
  (three footmen at a 0.3 s attack, the opponent's hits are 0.8 of the others'); `stat_panel.lua` measures with `I030`
  (+3 % Attack Speed) in place of the Sabre. The Fetish's in-game test fields the second and third player's heroes as
  Player 1 and 2 units registered in `udg_HeroPlayer[2..3]` for the test.
- **Loot per kill** (`design/boss_loot.md` table, analytic, 3 participants): the 12 % group adds 0.12 kinds and 0.12 x the
  unique's gold: Vulfern 5.62 kinds, +96 gold; Bernaoz +132; Taro +144; Noaru +360; Amatista +156 for the unique and -80 for
  the gear slot without the Sting (it was priced 70 x 15), so +76.
- **In game (G9 game-lane run, 2026-12-08, macOS).** Every assumption held, no fallback needed (`systems/libs.md` "Boss
  uniques"): the four `ANcl` actives cast from the inventory, a real click on the Sabre and then on a footman starts the
  Duel, the script cooldown shows on the item through drop and pickup, the 1 s attack re-issue holds creeps, Bloodlust
  changes another player's hero's attack cooldown. `UnitUseItemPoint` returns false for the Orb although it casts, so the
  tests check the dash. Captures of the six tooltips and five effects in `~/Downloads/claude/restoria/screens/unique_*`.
