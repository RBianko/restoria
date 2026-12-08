# Tier-2 profession skills (design draft, 2026-11-30)

Status: design; the core of sections 1, 2 and 7 is in code, and the first slice is live (2026-11-30: Rider, Sorcerer,
Prophet, Defender; as built, with deviations, in `systems/heroes.md` "Tier-2 professions"); batch A (Fallen, Paladin,
Overlord, Warcrafter, The Seer) and batch B (Soul Warden, Keeper, Herald, Sniper, Damned) are in code and merged, deviations
marked "As built" in their sections (batch B: 4.8, 4.9, 4.11, 4.13, 4.14). Written while the owner was away; every point marked **[decision]** was
decided without him and is listed again in "Open questions for the owner". Source of the professions and their rough
skill ideas: owner doc tab "Классы"; budget language: tab "Баланс"; tier-1 numbers: `src/heroes/skill_scaling.lua`
(the source of truth; the table in `systems/heroes.md` is partly older than the 2026-11-30 retune).

## 0. Revision 2: ultimates and kit changes (owner comments 2026-11-30 afternoon)

Supersedes every older line below that disagrees. Owner comments are on the doc tab "Tier-2 скиллы — черновик";
the design choices that fill the gaps are the main session's. Status: every row of 0.2 is built: 0.1 and the
Defender row (0.3), Fallen and Soul Warden (0.4), the eight ultimates (0.5), Keeper, Prophet and Paladin (0.6).

### 0.1 Progression
- At level 40 the tier-2 hero gets **all 4 regular skills at level 1** (as built) **plus the ultimate, locked**.
- Regular skills have **5 levels**: Tier-2 Book I (hero 45) 1 → 2, Book II (50) 2 → 3, **Book III (55) 3 → 4, Book IV
  (60) 4 → 5** (new items, sold where Book II is sold; prices 4500 / 5500). Kept tier-1 skills (K) still use tier-1 books.
- **Ultimate = 5th skill, 3 levels.** From the transition it sits on the command card **dark (disabled)**; its tooltip
  says "Unlocks at level 50 with an Ultimate Tome". Owner idea for the dark icon: a techtree requirement (`areq`) on a
  hidden upgrade (name it so the stock "Requires:" line reads well, e.g. "Ultimate Tome (level 50)") that the script
  researches for the player when the ultimate is learned. Fallback if the requirement does not darken an already added
  ability in game: `BlzUnitDisableAbility(hero, id, true, false)`. Pick by an in-game probe, record the fact in `libs.md`.
- **Ultimate Tome** (one new item type for every profession, persists in inventory and in the save code): used by a
  tier-2 hero at level ≥ 50 learns the ultimate (locked → 1), a second one at ≥ 55 raises it to 2, a third at ≥ 60 to 3.
  Used too early, or by a hero without a tier-2 profession, or at max level: message, the item is not consumed.
- Tome sources: `dw_grif` quest completion gives one to every completing player; Grif drops one at 25 % per kill.
- Save: the ultimate's level is stored like any profession skill (0 = locked). Append-only rules hold; old codes load
  with the ultimate locked.

### 0.2 Kit changes
Numbers: regular skills L1-L5 at hero 40-60 by the section-2 scaling rule; ultimates L1-L3 at hero 50 / 55 / 60.
Caster multiplier × 1.5 is already inside the numbers below.

| Profession | Change |
|---|---|
| Defender | **Shield Wall becomes the ultimate**: active, no target, lasts 10 / 12 / 14 s, CD 90 / 80 / 70, mana 100. Effect kept: takes −25 / −30 / −35 % damage, deals −25 % attack damage, takes 20 / 25 / 30 % of the damage allied heroes within 400 receive. The toggle is gone. **New regular: Shield Slam** — enemy target, melee range: physical 120 + 3 × ARM, stun 1 s, the target deals −20 % damage for 6 s; CD 10, mana 50 (stun 1 / 1 / 1.25 / 1.25 / 1.5 s, weaken 20-28 % by +2 per level). |
| Fallen | **Wrath** adds +15 % attack speed and +10 % move speed, the Fallen takes **+12 %** damage (mirror of Ward), and every attack hurts him for 10 % of the damage it dealt (anti-lifesteal, never below 1 HP). **Ward** adds: every hit on him heals him for 10 % of the damage **after** block and armor (`Damage.onAfter`, final amount). L2-5: AS/MS/self-hit/heal shares +2 % per level. **Soul Harvest**: a soul lasts **60 s** (all refresh on a new soul) and each soul gives +1 % attack speed, +1 % attack damage, +1 % move speed; max souls 3-7. Dark Strike still spends them. **Ultimate: Deathless Rage** — 8 / 9 / 10 s: his life cannot drop below 1; when it ends he heals 30 / 40 / 50 % of the damage taken during it; CD 120 / 105 / 90, mana 100. |
| Soul Warden | **Primary INT.** New lineage skill **Primal Balance** (U ← Druid Armour, passive): every point of STR, AGI and INT gives exactly 0.5 attack (base-damage delta = 0.5 × (STR + AGI + INT) − the engine's primary INT bonus, tracked like `UnitDeltas`, recomputed on the 1 s `HeroPassives` tick). **Mode** = STR ≥ AGI → **Bear** (tank), else **Wolf** (DD); show the mode (buff icon or floating text on change). Primal Balance itself: Bear — 25-33 % chance to block 20 + 0.25 × STR of an attack; Wolf — +10-18 % attack speed and 8-12 % dodge. All skills scale from **S = max(STR, AGI)**: **Spirit Leap** 130 + 1.1 × S; Bear: Spirit Bound (as built); Wolf: Rend, targets take +15-23 % damage from the Warden for 6 s. **Maul** 130 + 1.05 × S; Bear: 0.5 s stun + the Spirit Form splash (as built); Wolf: bleed 40 % of the hit over 4 s, ×1.5 on a Rended target. **Spirit Form** 15 s; Bear: as built; Wolf: +25 % AS, +15 % MS, 15 % lifesteal. Stat growth: pick so the level-40 attack stays within ±10 % of today's. **Ultimate: Spirit Beast** — 20 / 25 / 30 s; Bear: one spirit bear (HP 1500 + 15 × STR, taunts non-boss enemies within 300 every 3 s); Wolf: two spirit wolves (attack 40 + 0.4 × AGI each); CD 120 / 105 / 90, mana 150. |
| Keeper | Owner: half healer, half DD — 2 heal/buff + 2 DD/disable. Lifebloom and Barkskin (heal/buff), Thornbind (DD/disable, as built). **Grove Guardian becomes the ultimate**: treant 30 / 35 / 40 s, HP 600 + 8 × INT (+100 per level), regen aura 10 + 0.10 / 12 + 0.12 / 14 + 0.14 × INT HP/s, and a heal of 150 + 1.5 × INT on allies within 400 when it lands; CD 90 / 80 / 70, mana 150. **New regular: Insect Swarm** — point, r 250: DoT 6 s, total 180 + 1.5 × INT, and silence 2 s (`DummyCast` of a Silence copy); CD 12, mana 70. |
| Prophet | **Resurrection becomes the ultimate**: 30 / 40 / 50 % HP and mana, CD 150 / 120 / 90, channel 3 s. **New regular: Holy Nova** — no target, r 450: heals allied units 120 + 1.0 × INT, damages enemies 80 + 0.7 × INT; CD 9, mana 70. |
| Paladin | **Ultimate: Divine Aegis** — ally hero or self: immune to damage 3 / 3.5 / 4 s, then healed 300 + 3.0 / 350 + 3.1 / 400 + 3.2 × INT; CD 120 / 105 / 90, mana 150. |
| Overlord | **Ultimate: Plague Nova** — enemies within 500: DoT 10 s, total 400 + 3.0 / 460 + 3.1 / 520 + 3.2 × INT; an enemy that dies with Plague on it heals the Overlord 5 % of his max HP; CD 90 / 80 / 70, mana 200. |
| Warcrafter | **Ultimate: War Drums** — allies within 900 for 12 s: +25 / 30 / 35 % attack speed, +15 / 18 / 21 % move speed, +10 / 12 / 14 % damage; CD 90, mana 150. |
| The Seer | **Ultimate: Maelstrom** — point, r 400, 6 s: 2 zaps per second on random enemies inside, 45 + 0.40 / 50 + 0.45 / 55 + 0.50 × INT each, every zap adds 1 Static, enemies inside slowed 30 %; CD 90, mana 175. |
| Rider | **Ultimate: Whirlwind** — 5 / 6 / 7 s spin (Bladestorm `AOww` base, its damage 0), he can move; 2 pulses per second, r 300, 50 + 0.45 / 56 + 0.50 / 62 + 0.55 × STR to each enemy; CD 90 / 80 / 70, mana 120. |
| Sorcerer | **Ultimate: Meteor** — point, lands after 1.5 s (telegraph circle), r 350: 450 + 3.6 / 510 + 3.7 / 570 + 3.8 × INT, stun 1.5 s, burning ground 4 s for 25 % more; sets attunement Fire; CD 90 / 80 / 70, mana 200. |
| Herald | **Ultimate: Final Crescendo** — 10 / 12 / 14 s: War Song triples (as Crescendo), every Herald attack crits, Rallying Verse fires once at the start; CD 90 / 80 / 70, mana 120. |
| Sniper | **Ultimate: Deadeye** — enemy up to 1800: 1.5 s aim (red line), then a shot for 500 + 4.0 / 575 + 4.1 / 650 + 4.2 × AGI that ignores armor; CD 60 / 50 / 40, mana 100. |
| Damned | **Ultimate: Requiem** — enemies within 600: +20 / 25 / 30 % damage taken for 8 s, slowed 30 %, non-boss enemies feared 2 s; CD 90 / 80 / 70, mana 175. |

- The ★ "signature granted on transition" idea is gone (everything regular is granted); the ultimate is the signature.
- Every ultimate is an active skill with a cooldown; numbers above are L1 / L2 / L3.

### 0.3 Built (branch `tier2-ult-core`, 2026-11-30)
Built: the ultimate core of 0.1 (locked ult at the swap, Ultimate Tome, its two sources, save), Books III and IV, and the
Defender row of 0.2. Not built yet: the ultimates and kit changes of the other 13 professions (their rows have no `ult`).
Code and the recipe for the next ultimates: `systems/heroes.md` "Tier-2 ultimates".
As built:
- Lock: the owner's idea works. Every ult has `areq` on the upgrade `R2U0` "Ultimate Tome (level 50)"; the script
  researches it for the player when the ult is learned and takes it back (`BlzDecPlayerTechResearched`) when the
  player's hero has a locked ult. Measured in game: the order is refused while locked, cast once researched, refused
  again after the decrease (`libs.md`); a screen capture during the test shows the button dark, then bright.
- The ult button is at (2, 1), key D (the regular skills keep Q W E R).
- Ultimate Tome `I2U1`: not perishable and without charges, so a refused use needs no refund; picked up from hero level 45.
- Save: the ult level is the last saved skill level. Defender codes from before revision 2 load with Shield Wall's
  level on Shield Slam (same slot, the books paid for that slot are kept) and the ult locked.
- Defender: Shield Wall is a new object `A2D6` (`Absk`, timed in Lua, buff `B2D2` only shows it); the toggle `A2D2` and
  buff `B2D1` are deleted. Shield Slam `A2D5` is `ANcl` (order `slow`, range 200) with the stun from a dummy Storm Bolt
  copy `A2D7`; the weaken is a mark on the target that cuts every hit it deals (attacks and spells).
- Books III/IV: also sold by the Gravewatch Spellbooks Vendor `n5B0` (Book II's other seller).

### 0.4 Built: Fallen and Soul Warden (branch `tier2-rev2-melee`, 2026-11-30)
Code and numbers as built: `systems/heroes.md` "Tier-2 professions" (Fallen, Soul Warden). Object changes:
`tools/objops/tier2_rev2_melee_<w3a|w3h|w3u>.json`. As built:
- Fallen: Wrath's +12 % damage taken is flat over the levels (the row lists it apart from the growing shares); AS
  15..23 %, MS 10..18 %, self-hit 10..18 %, Ward heal 10..18 % (+2 per level). The self-hit and the Ward heal use the
  hit as landed (after block, armor and every damage modifier). Souls: +1 % attack damage counts for attacks only.
- Deathless Rage is an `ANcl` (order `roar`), not an `Absk`: the Fallen already has Blood Pact on `berserk`, and two
  `Absk` copies on one hero share that order. The floor runs in the new `Damage.onFinal` phase (after every
  `onBefore`, so after `Difficulty` and Spirit Link). The heal-back counts the damage he would have taken (before the
  floor); counting only what landed would heal almost nothing once he sits at 1 HP.
- Soul Warden stats: STR 12 + 0.5, AGI 6 + 0.25, INT 10 + 0.4 per level, base damage 0 and dice 1d1 (all of the white
  attack is from the stats). Level 40: STR 31, AGI 15, INT 25, attack 36 (was 37: STR 51, base 5, 2d6). Growth alone
  could not do it: with the old base and dice the stat sum must be about 51 at level 40 (STR about 23); clearing base and
  dice lets it be 71. The lower STR and INT would cost 300 HP and 60 mana at level 40 (an INT hero with 125 mana could
  not cast the 150-mana ultimate at 50), so base HP `uhpm` 1 → 301 and base mana `umpm` 0 → 60 keep the level-40 HP (766) and
  mana (185) as before; per level he now gains 7.5 HP and 2 mana instead of 15 and 3.75.
  Superseded 2026-12-02 (`design/profession_stats.md`, applied): the Wrath is on the tier-2 STR template (STR 21 + 1.5,
  AGI 14 + 0.9, INT 9 + 0.6, `upra` STR, `uhpm` 1, `umpm` 60 kept) and Primal Balance gives 0.25 attack per point, so the
  attack at 40 is 41 and HP 1186.
- Mode is read live (STR >= AGI Bear); Spirit Form keeps the mode of its cast. Shown as buffs `B6U1` / `B6U2` (hidden
  self auras) and a floating text on the change. Bear in Spirit Form: block chance +15 points (25 % → 40 % at level 1,
  the as-built 40 %). Wolf Spirit Form: lifesteal 15..23 % (+2 per level, the row gives L1 only), AS and MS flat.
- Rend and the bleed: the Warden's bleed ticks also get the Rend bonus. Maul's Bear stun is a dummy creep Storm Bolt
  (`A2U8`, 0.5 s).
- Spirit Beast: bear attack `30 + 0.3 x STR` and wolf HP `600 + 6 x AGI` are decisions (the row gives bear HP and wolf
  attack only). Units `n6U1` (`ngz1` copy) and `n6U2` (`osw1` copy), tinted blue.
- Save: Primal Balance replaces Druid Armour at index 1 (Defender precedent): old Soul Warden codes load Druid
  Armour's level (1-5, tier-1 books could have raised it) onto Primal Balance; the ult loads locked.

### 0.5 Built (branch `tier2-rev2-ults`, 2026-11-30): eight ultimates
The ultimates of Overlord, Warcrafter, The Seer, Rider, Sorcerer, Herald, Sniper and Damned, with the numbers of 0.2
(code and objects: `systems/heroes.md` "Ultimates of revision 2"). Their regular kits are unchanged. As built:
- Slows (Maelstrom, Requiem) are 30 % movement only; attack speed is not slowed.
- Requiem fears non-boss **creeps**: enemy heroes are skipped too, as Wail does.
- Deadeye is a channel (moving cancels the aim, the cooldown is spent) and its shot is elemental damage, the kind that
  ignores armor (a magic-immune target takes nothing).
- Whirlwind is not the Bladestorm `AOww` base of 0.2: Bladestorm made the Rider magic immune (boss elemental hits
  would miss him). It is an `ANcl` with a Cyclone effect on the Rider, who moves and attacks during the 5-7 s; the pulses
  read STR at each pulse.
- Plague Nova's death heal goes through `Heal.apply` (heal power adds to the 5 %); one heal per plagued death.
- War Drums buffs every allied unit within 900 (pets and summons too), not only heroes.
- Meteor's stun is a creep Storm Bolt from a dummy at the Sorcerer (missile speed 5000), so it lands a moment after the hit.
- Final Crescendo's Rallying Verse also rallies the Herald himself (as the regular Rallying Verse does).

### 0.6 Built: healers (branch `tier2-rev2-healers`, 2026-11-30)
Keeper, Prophet and Paladin rows of 0.2. Code and numbers per level: `systems/heroes.md` "Tier-2 professions"; object
changes: `tools/objops/tier2_rev2_healers_w3a.json` (no buffs or units needed).
As built:
- Save positions (Defender precedent): the new regular skill takes the index of the skill that became the ult, and its
  button slot. Keeper `A2K1, A2K5 Insect Swarm, A2K3, A2K4` + ult `A2K2`; Prophet `A016, A2P1, A2P2, A2P4 Holy Nova` +
  ult `A2P3`; Paladin's four are unchanged + ult `A2L4`. A code from before revision 2 loads the old Grove Guardian /
  Resurrection level onto Insect Swarm / Holy Nova and the ult locked.
- Grove Guardian and Resurrection keep their rawcodes (`A2K2`, `A2P3`; same `ANcl` base), cut to 3 levels. Divine Aegis
  is a new `ANcl` ally-hero target `A2L4`.
- Grove Guardian: the design gives no treant attack; it keeps the old curve at the matching hero level, 24 / 26 / 28 +
  0.25 x INT. The landing heal is the same at every level (150 + 1.5 x INT) and goes to injured allied units within 400
  of the point, the Keeper included.
- Insect Swarm: the DoT and the silence hit the enemies inside at the cast; the DoT follows them out of the circle.
  The silence is a dummy cast of the stock hero Silence `ANsi` (copy `A2K6`), constant 2 s on every level (the design
  gives one value). Cast range 700. The engine puts the silence buff only on units that have a spell, so plain melee
  creeps show no buff (`libs.md`).
- Holy Nova heals injured allied units (the Prophet too), not only heroes; order `roar` (free on the Prophet).
- Divine Aegis blocks hits that go through `Damage` (every attack and scripted spell); life taken with `SetWidgetLife`
  (Warcrafter's Spirit Link share, the Fallen's Blood Pact) is not blocked. The heal reads the Paladin's INT when the
  immunity ends.
- `SkillScaling` rows of an ult take `levels = 3` (Grove Guardian `A2K2`, Divine Aegis `A2L4`).

## 1. Kit structure and progression

- **Kit = 4 skills** per tier-2 profession (the owner's table lists 3 to 5 ideas per profession, mostly 4). [decision]
  - **1 lineage skill** from tier 1, either **K** (kept: same rawcode, same level, still raised by the tier-1 books
    `I02Y`/`I035`/`I037`/`I038`) or **U** (upgrade: a new tier-2 ability that replaces one tier-1 skill).
  - **3 new skills** (N), one of them the **signature** skill (marked ★).
  - The other two tier-1 skills are dropped. Mentor dialogue should say so before the quest.
- **Granted on transition** (`Professions.grantSkills` for a tier-2 row): K at its tier-1 level; U at level 2 if the
  parent tier-1 skill was level 3 or more, else level 1 (partial return of the books bought for it) [decision];
  the signature N at level 1.
- **Tier-2 books** (new item types, sold in the next location; owner plan): *Tier-2 Book I* learns a missing tier-2
  skill (level 0 → 1), *Tier-2 Book II* raises a tier-2 skill 1 → 2. Books III–V (2 → 5) come later. Tier-1 books never
  touch tier-2 skills and tier-2 books never touch K. [decision]
  Reviewer's addition: the transition happens at level 40 but the next location is 45+, so a fresh tier-2 hero would
  play five levels with two skills after giving up three. *Tier-2 Book I* is therefore also sold by every tier-2 mentor
  (same price as in the town); *Book II* only in the 45+ town. [decision]
- Every tier-2 ability has **5 data levels** (as tier 1); only levels 1–2 are reachable for now.
- Code consequences (for the implementer):
  - `PROFESSIONS` row for tier 2: `skills = {K or U, N1, N2, N3}` (append-only order, save v2 stores it), plus
    `inherits = {[U] = "<tier-1 code>"}` and `granted = {K or U, N1}`. The compile check that skills are unique is per row,
    so a K skill may appear in both rows.
  - Save v2 must store level 0 for an unlearned skill (N2/N3 before Book I).
  - `SkillBooks`: each book row gets a `skillTier` (1 or 2); candidates are filtered by the skill's tier; a 0 → 1 book
    uses `UnitAddAbility` instead of `SetUnitAbilityLevel`.
  - `Professions.swap` currently drops all skills (new hero, empty `uhab`); it must copy K levels and apply the U rule.

## 2. Budget used

Same method as the "Баланс" tab: damage per cast = share × hero auto-attack DPS × cooldown; half from `flat`, half from
`k × stat`; heals pass the base amount to `Heal.apply`; damage is `(flat + k × stat) × (1 + spell power)`.

| Reference | Tier-2 L1 (hero level 40) | Tier-2 L2 (hero level 45) |
|---|---|---|
| Hero auto-attack DPS, `2.5L + 5` | 105 | 117.5 |
| Primary stat at 50 % VP (≈ 3 × L, from the model's 35-level numbers) | 120 | 135 |
| Secondary stat (Paladin INT) ≈ 0.6 × primary | 72 | 81 |
| ATK (average attack, `Stats.attackDamage`) ≈ 1.45 × DPS | 150 | 170 |
| Tank armor (Defender) | 45 | 50 |
| Zone creep HP for 3 players, `(20L + 60) × 1.1` | 946 | 1056 |

- Shares: nuke 0.35, DoT 0.35–0.40, AoE 0.18 per target, aura/zone tick 0.12 per target, tank and hybrid nukes 0.25.
- Multiplier after the 2026-11-30 retune: **caster and Archer-line damage rows × 1.5** (Overlord, Seer, Warcrafter,
  Sorcerer, Keeper, Damned, Sniper). **Sorcerer uses × 1.5, not the Mage's × 2.2**: the Mage got × 2.2 for having only
  two combat skills; the Sorcerer has three. [decision] Melee rows (Defender, Fallen, Paladin, Rider, Soul Warden,
  Herald) × 1.0. Heals are never multiplied.
- Hero level per skill level [decision, assumption]: L1 at 40 (transition), L2 at 45, L3 50, L4 55, L5 60.
- **Scaling rule for L3–L5**: `flat_n = round5(flat_1 × (1 + 0.12 × (n − 1)))`; `k_n = k_1 + 0.05 × (n − 1)` for
  stat coefficients ≥ 0.5, `+ 0.01 × (n − 1)` for smaller ones; ATK and armor coefficients stay flat (those grow on their
  own). Percentages, durations and caps grow by the L1 → L2 step. L2 below already follows this rule.
- Durations, radii, CD and mana are per-level object data; numbers are in the tables below.

## 3. Party roles (3–7 players)

| Role | Professions | Niche (no two the same) |
|---|---|---|
| Tank | Defender | Hard taunt, damage share for allies near him, thorns |
| Off-tank / initiator | Soul Warden | Leap in, soft taunt (marked enemies hit others weaker), form |
| Melee bruiser | Fallen | Self-sustain, HP as a resource, two stances |
| Melee DPS, AoE | Rider | Momentum stacks, cleave, armor shred |
| Melee DPS, single target | Herald | Stealth opener, crits, party speed aura |
| Ranged physical DPS | Sniper | Line shots, kiting leap, hawk shreds armor |
| Caster, DoT | Overlord | Channels and spreading DoTs, radiance at close range |
| Caster, burst AoE | Sorcerer | Fire/frost attunement combos, mana aura |
| Caster, zone control | The Seer | Static stacks, line stun, ally storm shield, totem |
| Healer, direct | Prophet | Big heals, healing zone, resurrection |
| Healer, HoT + summon | Keeper | Stacking HoT that blooms, heals by damaging, treant |
| Battle healer | Paladin | Heals and hits with one button, brands that heal attackers |
| Support, buffs | Warcrafter | Banner zone, slow cloud, damage-sharing link |
| Support, debuffs | Damned | Doom Brand consumed by the party, fear, drain that heals allies |

Party-wide marks (each is consumed differently, no duplicates): Defender taunt, Soul Warden *Spirit Bound*,
Herald *Exposed* (crits), Damned *Doom Brand* (bonus per distinct hero), Paladin *Brand of Light* (heals the attacker),
Sniper hawk armor shred, Seer *Static* (own combo).

## 4. Kits per profession

Format per skill: target · numbers L1 / L2 · CD · mana · build notes · test. "Base" is the stock ability the object is
copied from (order string, targeting, art); all stock damage/heal fields are set to 0 and the script deals the amount
(same rule as tier 1). `ANcl` (Channel) is the generic base where no stock spell fits: any target type, own order
string, no stock effect.

### 4.1 Defender (Knight → `H00M`) — main tank, STR
Lineage: **U Bulwark ← A008 Steel Armor**. Dropped: Shield Strike, Call of Courage (Paladin keeps it).
Gallery unit `H00M` already has `A04E` in its data (uses B01B/B01C): check it is not in `uhab`.

| Skill | What it does | L1 | L2 | CD / mana |
|---|---|---|---|---|
| ★ Shield Wall (toggle) | On: Defender takes less damage, deals −25 % attack damage, and takes a share of the damage allied heroes within 400 receive | −20 % taken, 15 % shared | −25 %, 20 % | 3 / 0 |
| Shield Charge | Dash to an enemy (range 700), damage from armor to it and enemies within 250 of it, they attack the Defender | 160 + 3.5 × ARM, taunt 3 s | 180 + 3.5 × ARM, 3.5 s | 12 / 60, 65 |
| Retribution (passive) | Melee attackers take damage per hit (once per 0.5 s per attacker) | 15 + 0.10 × STR | 17 + 0.12 × STR | — |
| U Bulwark (passive) | Armor and max HP (and Parry 5..8 % since 2026-12-08) | armor 4 + 0.05 × STR, +6 % HP | 5 + 0.05 × STR, +8 % HP | — |

- Shield Wall: base Immolation `AEim` (toggle orders `immolation` / `unimmolation`, buff shows the stance; damage and
  mana drain 0). Scripted in `Damage.onBefore`: target has the buff → `amount × (1 − r)`; source has the buff and
  `isAttack` → × 0.75; target is an allied hero within 400 of a Defender in stance → `amount × (1 − s)` and
  `Damage.deal(source, defender, amount × s, PHYSICAL)` (his armor applies). Guard: a redirected hit is never redirected
  again (flag on the nested event or a `redirecting` set). Positional decision: allies stand near him, he stands in front.
  Not Defend `Adef`: UnitDex detects removal through the `undefend` order. Test: dummy hits an allied hero next to the
  Defender for 100 → hero loses 85, Defender gets a physical hit of 15 before armor; the same hit at 600 range → 100.
- Shield Charge: base `ANcl` unit target (enemy). Dash helper (slide 0.3 s, `SetUnitX/Y`, stop on unpathable).
  Damage physical: `flat + k × BlzGetUnitArmor(caster)`. Taunt: every 1 s for the duration `IssueTargetOrderById(u,
  ORDER_attack, defender)` on non-hero enemies; bosses ignore it (their scripts re-order). Test: two dummies attacking
  another hero switch to the Defender within 1 s; damage = formula with the hero's armor.
- Retribution: `Damage.onAfter`, `isAttack`, distance ≤ 250, per-attacker 0.5 s cooldown, `Damage.deal` ELEMENTAL.
  Passive icon: copy of Evasion `AEev` with 0 % (shows an icon, does nothing; same idea as A01B on Hardened Skin).
  Test: 10 melee hits in 3 s from one attacker → 6 procs.
- Bulwark: `HeroPassives` row like Steel Armor (STR part into `UNIT_RF_DEFENSE`, only the added part tracked) plus a
  max HP delta via `BlzSetUnitMaxHP` (tracked delta, recomputed on item change). Base: Devotion Aura copy (flat part)
  as A008. Test: STR +20 → armor +1; item with +500 HP → HP bonus recomputed.
- Synergy: Prophet/Keeper heal one target; Warcrafter Spirit Link and Shield Wall both spread damage (Shield Wall runs
  first). Overlap with tier 1: Bulwark replaces Steel Armor (armor rule kept, `3 +` so L1 equals Steel Armor L5).

### 4.2 Fallen (Knight → `H000`) — melee bruiser, STR, self-sustain
Lineage: **U Dark Strike ← A009 Shield Strike**. Dropped: Steel Armor, Call of Courage.
`H000` object data is back (Padshii abilities A04C, A04J, A04K, A04M, A04N, A04O–A04S, A04U, buffs B01D/B01E) but no
code and no profession row (`backlog.md`). Reuse a Padshii rawcode only where its base matches the table below;
otherwise new objects, and remove the old ones from `H000`'s `uhab`.

| Skill | What it does | L1 | L2 | CD / mana |
|---|---|---|---|---|
| ★ Fallen Stance (toggle) | Wrath: stronger attacks. Ward: less damage taken. Changes Dark Strike | Wrath +15 % attack dmg / Ward −12 % taken | +18 % / −15 % | 2 / 0 |
| U Dark Strike | Melee hit from ATK and a self-heal from STR; Wrath: +30 % damage, Ward: heal × 2; +15 % per soul to both, spends all souls | 145 + 0.95 × ATK, heal 40 + 0.4 × STR | 165 + 0.95 × ATK, heal 45 + 0.45 × STR | 8 / 50, 55 |
| Blood Pact | Pay 15 % of current HP: attack speed and lifesteal | 8 s, +30 % AS, 20 % lifesteal | 9 s, +35 %, 25 % | 20 / 0 |
| Soul Harvest (passive) | An enemy that dies within 3 s of the Fallen's hit gives a soul (expire 20 s after the last) | max 3 souls | max 4 | — |

- Fallen Stance: Immolation `AEim` toggle like Shield Wall; the buff = Wrath, no buff = Ward. `Damage.onBefore` only.
  Owner's ideas "stance tank/dd" and "buff +armor/+AS" are merged into it. Test: in Wrath an attack of 100 → 115; in
  Ward a hit of 100 on him → 88.
- Dark Strike: base Storm Bolt `AHtb` copy with stun 0 (melee range 150, missile art optional) or `ANcl`. Physical
  `Damage.deal` of `flat + k × Stats.attackDamage(caster)`, then `Heal.apply(caster, caster, heal)`. Needs a new
  `SkillScaling` stat source `ATK`. Test: amount at Wrath/Ward with 0 and 2 souls; souls reset to 0 after the cast.
- Blood Pact: base Berserk `Absk` (stock AS buff; its "damage taken increase" field 0). HP cost: `SetWidgetLife(hero,
  life × 0.85)` at effect (never below 1). Lifesteal: `Damage.onAfter` with `isAttack` and the buff → `Heal.apply`.
  Test: life drops 15 %, 3 attacks heal 20 % of the damage they dealt.
- Soul Harvest: `Damage.onAfter` stores `lastHit[target] = {fallen, time}`; `EVENT_PLAYER_UNIT_DEATH` checks it.
  Souls shown as a floating "+1 soul" and an orbiting effect per soul. Passive icon: `AEev` 0 %.
  Test: two dummies killed by the Fallen → 2 souls; a kill 4 s after his last hit → none.
- Synergy: Rider/Sorcerer AoE feed souls; Fallen is the second frontliner when Defender is absent.
- As built (batch A): H000 became a STR hero (it was AGI). The toggle is named Wrath Stance (on = Wrath, off = Ward).
  Dark Strike is an `ANcl` unit target (order `thunderbolt`), not a Storm Bolt copy. A soul comes from any damage of the
  Fallen (spells too) whoever kills; souls show as floating text, no orbiting effect. Blood Pact costs no mana.

### 4.3 Paladin (Knight → `H00P`) — battle healer, STR primary, INT secondary
Lineage: **K Call of Courage (A00Q)**. Dropped: Shield Strike, Steel Armor.

| Skill | What it does | L1 | L2 | CD / mana |
|---|---|---|---|---|
| ★ Holy Shock | Ally: heal from INT. Enemy: holy damage from STR | heal 125 + 1.75 × INT / dmg 95 + 0.8 × STR | 140 + 1.8 × INT / 105 + 0.85 × STR | 6 / 45, 50 |
| Seal | Enemy: DoT from STR for 6 s. Ally: HoT from INT for 6 s | DoT 125 + 1.05 × STR / HoT 190 + 2.6 × INT | 140 + 1.1 × STR / 215 + 2.65 × INT | 12 / 55, 60 |
| Brand of Light (passive) | Attacks have a chance to brand the target (5 s); the next ally hero attack on it heals that ally; +STR and +INT | 20 %, heal 30 + 0.5 × INT, +4 % STR/INT | 22 %, 35 + 0.55 × INT, +5 % | — |
| K Call of Courage | (tier 1, unchanged) | | | |

- Holy Shock: base `ANcl` unit target, targets allowed: friend, enemy, self (Holy Light cannot target living enemies).
  Branch on `IsUnitEnemy`. Enemy damage ELEMENTAL. Test: ally gets exactly the heal × (1 + heal power); enemy gets
  the damage; a structure is ignored.
- Seal: base `ANcl` unit target or Inner Fire `Ainf` copy for ally art; reuse `SHAPES.dot` / `SHAPES.hot` with a
  per-target branch (two numbers per row: `flat/k` and `allyFlat/allyK`). Test: hit count 6 and totals.
- Brand of Light: `Damage.onAfter` (`isAttack`, source = Paladin, `GetRandomInt`) sets the mark; next `isAttack` from any
  allied hero on the marked target consumes it and heals the attacker (the Paladin's INT and heal power). Stat part:
  attribute bonus base `Aamk` with STR/INT fields set per hero by `HeroPassives` (like A01E, base stats so it never
  feeds itself). Test: force the proc (chance 100 % in test data or a test hook), another hero's attack heals him.
- Synergy: melee party (Rider, Herald, Fallen) consumes brands; Call of Courage still the party armor shout.
  Overlap: Seal ally HoT vs Keeper Lifebloom — Seal is one non-stacking HoT on a 12 s CD.
- As built (batch A): Holy Shock and Seal are `ANcl` unit targets (orders `holybolt`, `innerfire`). One Seal per unit, a
  recast replaces it. The Paladin's own attacks never use his brand, so it stays a party mechanic (a solo Paladin gets
  only the stat part); one brand per target; the heal uses the Paladin's INT at the moment it pays out. Brand L3-5 heal
  40 / 45 / 50 + 0.6 / 0.65 / 0.7 x INT.

### 4.4 Overlord (Warlock → `H003`) — caster, DoT, INT
Lineage: **K Curse (A01I)** (the "short DoT" of the owner's list). Dropped: Magic of Darkness, Deception of Death.

| Skill | What it does | L1 | L2 | CD / mana |
|---|---|---|---|---|
| ★ Soul Siphon (channel) | Channel up to 4 s on an enemy: damage every 0.5 s, heals himself 40 % of it; breaks beyond 800 | total 285 + 2.35 × INT | 320 + 2.4 × INT | 12 / 80, 90 |
| Hex of Decay | Long DoT (12 s); when the target dies, the hex jumps to the nearest enemy within 450 with the rest of its time and damage | total 275 + 2.3 × INT | 310 + 2.35 × INT | 10 / 60, 70 |
| Dread Radiance (passive) | Enemies within range take damage every second | r 300, 10 + 0.08 × INT /s | r 325, 11 + 0.09 × INT /s | — |
| K Curse | (tier 1, unchanged) | | | |

- Soul Siphon: base Life Drain `ANdr` (channel, tether art, break distance; drain fields 0). Timer 0.5 s while
  `GetUnitCurrentOrder(caster)` is the drain order and the target is alive; `Damage.deal` ELEMENTAL, `Heal.apply`
  40 % of the dealt amount. Needs a small channel helper (no `ENDCAST` handling in `Spells` today). Test: full channel
  = 8 ticks, total = formula; moving the caster stops ticks.
- Hex of Decay: `SHAPES.dot` variant with a state `{remainingTicks, perTick}` per target; on death
  (`EVENT_PLAYER_UNIT_DEATH`) move the state to the nearest enemy in 450 (`unitsNear`). Base: Shadow Strike `AEsh` copy
  (missile art, buff) with all damage 0, as A01M. Test: kill the first dummy after 4 ticks → the second dummy takes the
  remaining 8 ticks; no jump when no enemy is in range.
- Dread Radiance: 1 s timer over Overlords; enemies near the caster (`aoeTarget` filter) get `Damage.deal` ELEMENTAL.
  Risk/reward: the caster has 0 armor and must stand close. Passive icon `AEev` 0 %. Test: 3 dummies at 250 take 3 ticks
  in 3 s, one at 400 takes none.
- Budget: shares 0.30 + 0.35 + 0.12 per target, plus Curse; × 1.5. Synergy: Rider/Seer AoE finishes targets so Hex
  jumps; Damned Doom Brand counts the Overlord's DoT ticks as his one proc.
- As built (batch A): the Life Drain object lasts 4.25 s so the 8th tick lands inside the channel; the self-heal goes
  through `Heal.apply` (heal power applies); the copy keeps `Ndr1` 0.0001 because the engine refuses `drain` at 0 (in game 2026-11-30). Hex jumps only to an enemy without this Overlord's hex; a recast on the same
  target restarts it. Dread Radiance also hits sleeping creeps the Overlord walks past (it pulls them).

### 4.5 Warcrafter (Shaman → no hero unit yet) — support, buffs, INT
Lineage: **K Combat Balance (A01R)** (owner's "buff HP regen"). Dropped: Lightning Strike, Inspiration.
**Missing object:** the gallery unit `nchw` is a stock fel orc creep renamed, not a hero. A custom hero unit (copy of
a tier-2 hero, `nchw` model, empty `uhab`) is needed before the row can exist (`backlog.md`).

| Skill | What it does | L1 | L2 | CD / mana |
|---|---|---|---|---|
| ★ War Banner | Plants a banner (12 s, r 450): allies inside deal more damage and get armor | +10 % dmg, +3 armor | +12 %, +4 | 25 / 75 |
| Thunder Cloud | Cloud on a point (6 s, r 250): enemies inside slowed; one lightning per second on a random enemy inside | −25 % MS, −15 % AS, zap 20 + 0.2 × INT | −30 %, −20 %, 25 + 0.25 × INT | 16 / 70 |
| Spirit Link | Links allied heroes within 600 (max 5 incl. himself): damage any of them takes is split evenly | 6 s | 8 s, and −10 % total | 40 / 100 |
| K Combat Balance | (tier 1, unchanged) | | | |

- War Banner: base `ANcl` point target; create a banner unit (new invulnerable ward type, banner model, timed life 12 s)
  carrying a Devotion Aura copy (armor, engine handles range). Damage bonus scripted in `Damage.onBefore`: source is an
  allied hero within 450 of a live banner of the same team → × (1 + b) (attacks and spells). Test: hero next to the
  banner deals 110 instead of 100; at 600 deals 100; armor +3 while inside.
- Thunder Cloud: point target, cloud = ward unit with Tornado Slow Aura `Aasl` (affects enemies; stock MS/AS fields)
  and a cloud model, timed life 6 s; 1 s timer zaps one random enemy in 250 (`Damage.deal` ELEMENTAL, `AddLightning`
  art). Test: dummy inside is slowed (`GetUnitMoveSpeed` lower), takes 6 zaps alone.
- Spirit Link: base `ANcl` no target (or Roar `AUav`/`ANhw`-like no-target art). `Damage.onBefore` (registered after
  Shield Wall): target linked and hit not from the link → keep `amount / n` on the target, subtract `amount / n` from
  each other linked live hero with `SetWidgetLife`, never below 1 HP (the link never kills; the original target takes
  what could not be shared). Life change, not damage: no recursion, no kill credit issues. Owner's 4th idea "teaser?"
  was unclear; Spirit Link replaces it [decision]. Test: 3 linked heroes, one takes 300 → each loses 100.
- Synergy: banner + Rider/Herald melee; cloud slows packs for Sorcerer's delayed Flamestrike; link before boss novas.
- As built (batch A): the hero is `H2W0` (copy of H00S, fel orc warlock model). The banner bonus counts for any allied
  unit inside (pets, summons), not only heroes. Spirit Link: L3-5 last 10 / 12 / 14 s and cut 12 / 14 / 16 %; only damage
  from enemies is shared; the Warcrafter alone still gets the cut. Thunder Cloud L3-5 slow 35 / 40 / 45 % move,
  25 / 30 / 35 % attack, zap 30 / 35 / 40 + 0.3 / 0.35 / 0.4 x INT. The slow fields are negative (positive values sped enemies up) and the slow buff is removed when the cloud ends.

### 4.6 The Seer (Shaman → `H00S`) — caster, zone control, INT
Lineage: **U Chain Lightning ← A00T Lightning Strike**. Dropped: Combat Balance, Inspiration.

| Skill | What it does | L1 | L2 | CD / mana |
|---|---|---|---|---|
| U Chain Lightning | Lightning that bounces (r 500), −25 % per bounce; every hit adds 1 Static (max 3, 8 s) | 220 + 1.85 × INT, 2 bounces | 245 + 1.9 × INT, 3 | 8 / 50, 55 |
| ★ Earthsplitter | Line 800 long, 250 wide: damage, 0.75 s stun; +20 % per Static on the target, Static spent | 170 + 1.4 × INT per target | 190 + 1.45 × INT | 12 / 75, 85 |
| Storm Shield | On an ally for 8 s: enemies within 200 of the ally take damage every second, +1 Static every 2 s | 10 + 0.08 × INT /s | 11 + 0.09 × INT /s | 15 / 60 |
| Storm Totem | Totem on a point (15 s): zaps the nearest enemy in 600 every 1.5 s; when the Seer casts Chain Lightning within 800 of it, it casts a 50 % copy | zap 20 + 0.15 × INT | 22 + 0.17 × INT | 30 / 90 |

- Chain Lightning: base `ANcl` unit target (stock `AOcl` would bounce its art to other targets than the script).
  Cast time 1.5 s since 2026-12-03 (`design/cast_time.md`); the totem echo starts at the finish.
  Scripted bounces with `unitsNear` (nearest not yet hit), `AddLightningEx` art destroyed after 0.25 s. Static stacks
  in the shared marks store. Test: 3 dummies in a row → amounts 100 %, 75 %, 56 %; Static = 1 on each.
- Earthsplitter: base Impale `AUim` (stock line, stun, art; damage 0). Damage scripted: enemies within 125 of the segment
  caster → caster + 800 × direction (new line helper, distance to segment). Test: dummy on the line takes damage, one
  200 off the line none; with 2 Static → × 1.4 and Static 0 after.
- Storm Shield: base Lightning Shield `Alsh` (any target, buff art, damage 0). 1 s ticks around the buffed unit.
  Test: 8 ticks on a dummy standing at 150 from the ally.
- Storm Totem: point target, ward unit (timed life 15 s); 1.5 s zap timer; the echo hooks the Chain Lightning handler.
  Overlap check: War Banner (Warcrafter) buffs, Storm Totem damages, Grove Guardian (Keeper) heals — three different
  zone summons. Test: totem alone zaps 10 times in 15 s; CL near it produces a second chain.
- As built (batch A): Chain Lightning bounces 2 / 3 / 3 / 4 / 4 times. Static belongs to the Seer who applied it. The
  Earthsplitter damage lands at the cast, the stun with the stock wave. One totem per Seer (a new one replaces it); the
  totem's echo also adds Static. The totem ward uses the stock Stasis Ward model. Storm Shield has `areq` cleared (the stock requirement refused the order on heroes).

### 4.7 Rider (Berserk → `H00N`) — melee DPS, AoE, STR
Lineage: **K Rage of the Berserker (A013)** (owner's "buff +AS +MS"). Dropped: Rage Strike, Weakening Scream (its
armor shred moves into Trample).

| Skill | What it does | L1 | L2 | CD / mana |
|---|---|---|---|---|
| ★ Momentum (passive) | Each attack adds a stack (max 5, lost 3 s after the last attack); at 5 the next attack is a Crushing Blow with bonus damage, stacks reset | +40 + 0.4 × STR | +45 + 0.45 × STR | — |
| Trample | Stomp around (r 300): damage, −armor for 6 s; spends all Momentum, +10 % per stack | 95 + 0.8 × STR per target, −4 armor | 105 + 0.85 × STR, −5 | 10 / 50, 55 |
| Cleave (passive) | Attacks splash to enemies within 200 | 25 % | 30 % | — |
| K Rage of the Berserker | (tier 1, unchanged) | | | |

- Momentum: `Damage.onAfter` / `onBefore` on `isAttack`; stacks per Rider; Crushing Blow adds the bonus in `onBefore`.
  Unverified: whether stock cleave splashes the amount changed by `BlzSetEventDamage` (autotest fact to add); if not, the
  bonus is dealt to the cleave targets by script. Test: 5 attacks → 6th hit is bigger by the formula; a 3.5 s pause
  resets stacks.
- Trample: base War Stomp `AOws` (art, stun 0). Armor shred: `BlzSetUnitArmor` delta per target, stored and removed
  exactly after 6 s or on death (same "only what we added" rule as Steel Armor). Test: dummy armor −4 for 6 s, back
  after; damage with 3 stacks = × 1.3.
- Cleave: Great Cleave `ANca` copy, object data only.
- Synergy: Warcrafter banner, Sorcerer frost slows, Overlord Hex jumps between the packs he kills.

### 4.8 Soul Warden (Battle Druid → `H00X`) — off-tank, initiator, STR
Lineage: **K Druid Armour (A01B)**. Dropped: Battle Fury, Spirit of Struggle.

| Skill | What it does | L1 | L2 | CD / mana |
|---|---|---|---|---|
| ★ Spirit Leap | Leap to a point (≤ 700): damage to enemies within 200 of the landing; they become Spirit Bound for 6 s (deal less damage to anyone but the Warden) | 130 + 1.1 × STR, −20 % | 145 + 1.15 × STR, −25 % | 14 / 60 |
| Maul | Melee hit; in Spirit Form also hits every Spirit Bound enemy within 300 for 60 % | 130 + 1.05 × STR | 145 + 1.1 × STR | 7 / 35, 40 |
| Spirit Form | 15 s: less damage taken, bigger model, Druid Armour block chance 25 % → 40 % | −20 % taken | −25 % | 45 / 100 |
| K Druid Armour | (tier 1, unchanged) | | | |

- Spirit Leap: base `ANcl` point target; dash helper (0.35 s arc: `SetUnitFlyHeight` up and down); landing AoE with
  `unitsNear`. Spirit Bound in the marks store; `Damage.onBefore`: source bound and target ≠ that Warden → × (1 − r).
  Soft taunt, distinct from Defender's hard taunt. Test: a bound dummy hits another hero for 80 instead of 100 and the
  Warden for 100.
- Maul: base Storm Bolt `AHtb` copy (stun 0, melee range) or `ANcl`; physical. Test: in form, 2 bound dummies nearby take
  60 % each.
- Spirit Form: base Berserk `Absk` (no target, timed buff; AS/MS/damage-taken fields 0) — not Metamorphosis (a hero
  morph may drop abilities added with `UnitAddAbility`) and not Avatar (spell immunity blocks friendly heals).
  `Damage.onBefore` reduction, `SetUnitScale` 1.3 and back, the A01B handler reads 40 % while the buff is on.
  Test: hit of 100 → 80 in form; block chance read as 40.
- As built [decision]: Maul is an `ANcl` (no stock Storm Bolt projectile to keep in sync). Spirit Form is timed in Lua
  (the `Absk` buff is only the visual, so a purge cannot desync it). Spirit Bound cuts every hit of the bound enemy
  (attacks and spells) on anyone but a Warden that bound it. Maul's splash needs the enemy bound by this Warden and
  within 300 of him. L3-5: bound and form reduction +5 % per level.

### 4.9 Keeper (Druid → `H00T`) — healer, HoT and summon, INT
Lineage: **U Lifebloom ← A00R Regeneration**. Dropped: Storm Magic, Magic of the Forest.

| Skill | What it does | L1 | L2 | CD / mana |
|---|---|---|---|---|
| U Lifebloom | HoT 8 s on an ally, stacks up to 3 (each cast refreshes); blooms (instant heal per stack) when it ends or the ally drops below 35 % HP (once) | per stack 105 + 0.85 × INT, bloom 50 + 0.4 × INT per stack | 120 + 0.9 × INT, bloom 55 + 0.45 × INT | 4 / 40, 45 |
| Thornbind | Root an enemy 2 s and damage it; 50 % of the damage heals the most injured allied hero within 700 of the Keeper | 195 + 1.65 × INT | 220 + 1.7 × INT | 10 / 55, 60 |
| Barkskin | On an ally for 10 s: less damage taken; Lifebloom on it heals +25 % | −15 % | −18 % | 18 / 50 |
| ★ Grove Guardian | Summons a treant at a point; allies within 400 of it regenerate HP | 25 s, HP 400 + 6 × INT, attack 20 + 0.25 × INT, 6 + 0.06 × INT HP/s | 30 s, 7 + 0.07 × INT HP/s | 45 / 120 |

- Lifebloom: base Inner Fire `Ainf` copy (as A00R, ally/self; armor/damage fields 0). Per-target state `{stacks,
  perTick, ends}`; one 1 s timer per target; bloom on expiry or in `Damage.onAfter` when life < 35 % of max.
  Test: 3 casts → 3 stacks, tick = 3 × per-stack tick; damaging the ally under 35 % triggers the bloom once.
- Thornbind: base Entangling Roots `AEer` (root art; damage 0); since 2026-12-03 an `ANcl` copy with a 1.5 s cast
  (`design/cast_time.md`), the root a `DummyCast` of the `AEer` copy `A3D1`. Damage ELEMENTAL, heal via `Heal.apply` (heal power of
  the Keeper). Test: root lasts 2 s; the injured ally gains 50 % of the dealt amount × (1 + heal power).
- Barkskin: base Inner Fire `Ainf` copy (different buff), `Damage.onBefore` reduction. Test: 100 → 85.
- Grove Guardian: base `ANcl` point; new treant unit type (Treant `efon` copy), stats set at summon with
  `BlzSetUnitMaxHP` / `BlzSetUnitBaseDamage`, timed life; aura ticks via `Heal.apply(keeper, ally, x)`. Test: HP and
  damage from INT; an injured ally at 300 gains 6 ticks in 6 s.
- Overlap: Paladin Seal HoT (single, no stacks); Prophet is the burst healer, Keeper the steady one.
- As built [decision]: Barkskin is an `ANcl` ally target, not `Ainf` (two `Ainf` copies on one hero share the
  `innerfire` order). The low-HP bloom fires when a hit would leave the ally under 35 %, before the hit lands (so it
  can save him from a killing blow), and ends that Lifebloom (no second bloom). Bloom k 0.40 / 0.45 / 0.50 ... (the
  table's L2 0.45 is off the +0.01 curve). Thornbind heals 50 % of what landed; "most injured" = lowest HP share among
  allied player heroes within 700, the Keeper included. Grove Guardian: one treant per Keeper (a recast replaces it),
  heals only injured allies, treant L2-5 = +50 HP and +2 attack per level (the table gives L1 only), heal per second
  6 / 7 / 8 / 9 / 10 + 0.06 / 0.07 / ... x INT (the curve rounds the flat 6 to 5).

### 4.10 Sorcerer (Mage → `H00U`) — caster, burst AoE, INT
Lineage: **U Flamestrike ← A01M Fire Magic**. Dropped: Ice Magic, Regeneration of Magic (its mana role moves into
Arcane Aura; the balance tab calls A018 "almost zero").

| Skill | What it does | L1 | L2 | CD / mana |
|---|---|---|---|---|
| U Flamestrike | Fire falls on a point after 0.8 s (r 225): damage and a 3 s burn. Sets attunement Fire | 140 + 1.2 × INT, burn 80 + 0.65 × INT | 155 + 1.25 × INT, burn 90 + 0.7 × INT | 10 / 80, 90 |
| Frost Nova | Enemy target: damage to it and enemies within 250 (+50 % on the main target), slow 40 % 3 s. Sets attunement Frost | 130 + 1.05 × INT per target | 145 + 1.1 × INT | 9 / 70, 80 |
| ★ Elemental Burst | Blast around himself (r 300). Fire: + burn 30 % over 3 s; Frost: stun 1 s; none: +25 %. Spends the attunement | 200 + 1.65 × INT | 225 + 1.7 × INT | 14 / 90, 100 |
| Arcane Aura (passive) | Allies within 900 regenerate mana; the Sorcerer gets spell power per allied hero inside (max 4; Spell Critical Chance since 2026-12-08) | +0.75 mana/s, +3 % SP each | +1.0, +4 % | — |

- Thermal Shock (rule inside Flamestrike and Frost Nova): Frost Nova on a burning target or Flamestrike on a slowed one
  → +30 % to those targets. Rewards alternating the two elements.
- Flamestrike: base Flame Strike `AHfs` (stock delay, art; all damage 0); the handler waits 0.8 s, then enumerates.
  Since 2026-12-03 an `ANcl` point copy with a 1.5 s cast (`design/cast_time.md`); the delay marker, pillar and embers
  are script effects; the Thermal Shock chill mark lasts 4.5 s (the stock slow 3 s), so the cast fits inside it.
  Positional: telegraphed, enemies can walk out. Test: dummy in the circle takes impact + 3 burn ticks; one that walked
  out after 0.5 s takes nothing.
- Frost Nova: base `AUfn` (stock slow, art; damage 0). Test: main target × 1.5; with Thermal Shock × 1.3.
- Elemental Burst: base `ANcl` no target or Thunder Clap `AHtc` art with 0 damage/slow. Frost stun needs a dummy cast
  of a hidden Storm Bolt copy (new `DummyCast` helper on the `h01T` dummy). Attunement = per-Sorcerer state.
  Test: each of the three variants; attunement cleared after.
- Arcane Aura: Brilliance Aura `AHab` copy (object data) + `Stats.addSource(hero, "spellPower", ...)` recomputed on the
  1 s `HeroPassives` tick. Test: 2 allied heroes in range → spell power +6 %.
- Budget: three damage skills, × 1.5. AoE-heavy: weaker on single bosses than Overlord and Sniper (intended).

### 4.11 Herald (Bard → `H00Q`) — melee DPS, single target, AGI
Lineage: **U Ambush ← A05T Wind Walk**. Dropped: Hiking Aura (idea moves into War Song), Cleansing Intelligence
(idea moves into Rallying Verse). Herald's ★ is the U skill itself, so on transition he gets Ambush and War Song; Lethal
Precision and Rallying Verse come with Tier-2 Book I. [decision]
The owner's table makes the Herald AGI ("удар от АГИ"); the Bard scales Wind Walk from INT. Check `H00Q`'s primary
attribute in object data.

| Skill | What it does | L1 | L2 | CD / mana |
|---|---|---|---|---|
| ★ U Ambush | Invisibility with speed; the first attack out of it deals bonus damage and Exposes the target for 6 s (allies' attacks +10 %, Herald always crits it) | 20 s, +30 % MS, bonus 170 + 1.0 × AGI + 0.5 × ATK | 25 s, +40 %, 190 + 1.05 × AGI + 0.5 × ATK | 10 / 60 |
| War Song (aura) | Allies within 600 move and attack faster; for 4 s after an Ambush hit the aura doubles | +8 % MS, +10 % AS | +10 %, +12 % | — |
| Lethal Precision (passive) | Crit chance; crit size grows with AGI | 15 %, × (1.6 + 0.003 × AGI) | 18 %, same | — |
| Rallying Verse | Removes negative buffs from allies within 400 and gives them +15 % damage for 4 s (Bard's cleanse, made a party button) | +15 % | +20 %, 5 s | 18 / 70 |

- Ambush: Wind Walk `AOwk` copy (5 levels, stock invisibility/speed; backstab damage 0), new rawcode; reuse the A05T
  backstab code path with a new row (`stat = AGI`, plus `ATK` part). Exposed in the marks store. Test: bonus = formula;
  target Exposed 6 s; an ally's attack on it is × 1.1.
- War Song: Endurance Aura `AOae` copy (object data). Crescendo: `UnitAddAbility` of a second hidden Endurance copy for 4 s,
  then remove (only remove what we added; libs.md fact on duplicate abilities). Test: ally AS field higher for 4 s.
- Lethal Precision: as built since 2026-12-07 there is no private roll: the learnt level is a live `Stats` source of
  `critChance` 15-27 % and `critDamage` 0.10 + 0.003 x AGI (`Herald.critStats`), rolled by the common crit rule
  (`CombatStats`, gold crit number), and an Exposed target is a sure crit through `Damage.critIf`. Not stock Critical
  Strike, so it reads AGI. Test: Exposed target → every attack × mult.
- Rallying Verse: base `ANcl` no target + `UnitRemoveBuffs(u, false, true)` (negative only) per ally within 400, plus
  the damage bonus in `Damage.onBefore`. Keeps the Bard's cleanse as a party button. Test: slowed ally loses the slow;
  damage × 1.15.
- Overlap: Rider is AoE sustained, Herald single-target burst; Exposed vs Damned Doom Brand differ (crit + 10 % vs one
  bonus per hero).
- As built [decision]: `H00Q` is AGI with the Bard's numbers, AGI and INT swapped (AGI 20 + 0.75 per level, INT 9 +
  0.5); since 2026-12-02 the tier-2 AGI template (AGI 21 + 1.5, STR 14 + 0.9, INT 9 + 0.6, `design/profession_stats.md`). The Herald crits his own Exposed target even before Lethal Precision is learned (x (1.6 + 0.003 x AGI)); the
  +10 % is for the other allies' attacks. Rallying Verse's bonus covers attacks and spells; L3-5 +5 % and +1 s per level.
  Crescendo is a hidden second Endurance Aura copy (`A2H5`, own buff) at War Song's level for 4 s.

### 4.12 Prophet (Enchantress → `H00V`) — healer, direct, INT
Lineage: **K Magic of Light (A016)** (owner's "heal target"). Dropped: Stream of Light, Magical Gift.

| Skill | What it does | L1 | L2 | CD / mana |
|---|---|---|---|---|
| ★ Sanctuary | Holy circle on a point (6 s, r 300): allies inside heal every second and take less damage | 20 + 0.2 × INT /s, −10 % | 22 + 0.22 × INT /s, −12 % | 20 / 110 |
| Wellspring | Ally for 10 s: mana regen; the next spell it casts in that time is free (cost refunded up to a cap) | +3 mana/s, cap 150 | +4, cap 200 | 25 / 50 |
| Resurrection | Channel 3 s on a point: revives every dead allied hero within 300 there | 30 % HP and mana | 40 % | 150, 120 / 150 |
| K Magic of Light | (tier 1, unchanged) | | | |

- Sanctuary: base `ANcl` point target (or Holy Light art); zone helper with 1 s ticks: `Heal.apply` to allied heroes and
  units inside; damage reduction in `Damage.onBefore` for targets inside a live zone. Positional: the party stacks.
  Test: ally inside gets 6 ticks; one outside none; hit 100 → 90 inside.
- Wellspring: base Inner Fire / `ANcl` ally; mana regen by a 0.5 s `SetUnitState` tick; the refund: next
  `EVENT_PLAYER_UNIT_SPELL_EFFECT` by that unit → `+ BlzGetAbilityManaCost(id, level − 1)` up to the cap.
  Test: ally casts a 70-mana spell → mana back.
- Resurrection: base `ANcl` point, channel 3 s (follow-through time; `SPELL_FINISH` vs interrupted). `ReviveHero(hero,
  x, y, true)` at its corpse position. **Code change needed:** `heroes/respawn.lua` revives after a 10 s sleep
  unconditionally; it must skip (and destroy the timer dialog early) when the hero is already alive. Bosses' "hero died"
  logic may also assume the 10 s. Test: dead hero within 300 revived at 30 % HP; interrupted channel revives nobody;
  the respawn timer does not move him to the village afterwards.

### 4.13 Sniper (Archer → `H00W`) — ranged physical DPS, AGI
Lineage: **K Archery (A01L)** (owner's "passive +atk"). Dropped: Arrow Fan, Spiked Net.
Bench note: Archer skills cost attack time. The kit is built so skills are instant or empower attacks.

| Skill | What it does | L1 | L2 | CD / mana |
|---|---|---|---|---|
| ★ Piercing Shot | Instant shot along a line (1000 long, 200 wide); every next enemy hit takes 20 % less | 250 + 2.05 × AGI (first) | 280 + 2.1 × AGI | 9 / 50, 55 |
| Fall Back | Leap to a point (≤ 400); enemies within 250 of the start are slowed 40 % 2 s; the next attack within 4 s deals bonus damage | +190 + 1.55 × AGI | +215 + 1.6 × AGI | 12 / 40 |
| Hawk Companion | Summons an invulnerable hawk for 45 s that attacks the Sniper's target; each hit −1 armor (6 s, stacking) | 15 + 0.25 × AGI per hit, max −3 | 17 + 0.27 × AGI, max −4 | 50 / 75 |
| K Archery | (tier 1, unchanged) | | | |

- Piercing Shot: base Shockwave `AOsh` (line missile art; damage 0, or Carrion Swarm `AUcs`); damage by the line helper
  sorted by distance from the caster. Physical. Test: 3 dummies on the line → 100 %, 80 %, 64 %.
- Fall Back: base `ANcl` point target; dash helper; slow by `DummyCast` of a hidden Slow `Aslo` copy; empowered attack in
  `Damage.onBefore` (`isAttack`, flag set, 4 s). Test: dash ends at the point (or the last pathable cell); next attack
  bigger by the formula.
- Hawk Companion: base `ANcl` no target; new flying unit type (hawk model, `Avul`), timed life 45 s; every 0.5 s
  `IssueTargetOrder(hawk, "attack", lastTarget[sniper])` (from `EVENT_PLAYER_UNIT_ATTACKED`); hawk damage scripted in
  `Damage.onBefore` (base damage 0 → set amount); armor shred with tracked `BlzSetUnitArmor` deltas. Not the storage pet
  `U002` (it flees combat by design). Test: hawk hits the Sniper's target; armor −3 after 3 hits, back after 6 s.
- As built [decision]: `H00W` (an `Hblm` copy, INT primary) is AGI now, AGI 20 + 1.0 and INT 13 + 0.5 per level
  (since 2026-12-02 the tier-2 AGI template, `design/profession_stats.md`).
  Piercing Shot is a Carrion Swarm `AUcs` copy (Shockwave fells trees). The Fall Back slow is a creep Slow `ACsw` copy
  cast by `DummyCast` (stock spells cast by the dummy need their upgrades). The hawk's engine hit is zeroed and the
  Sniper deals the scripted hit (kill credit, spell power, Doom Brand counts it as his); its shred stacks share one
  6 s timer refreshed by each hit. Hawk numbers L1-5: 15 / 17 / 19 / 21 / 23 + 0.25 / 0.27 / ... x AGI, max shred 3-7.

### 4.14 Damned (Cursed → `H023`) — support, debuffs and control, INT
Lineage: **K Scream of Terror (A019)** (enemies' attack −%). Dropped: Death Scream, Obsession.

| Skill | What it does | L1 | L2 | CD / mana |
|---|---|---|---|---|
| Drain Spirit | Tether to an enemy for 5 s (breaks beyond 750): damage every second, healing the lowest-% allied hero within 600 of the Damned for the same amount | total 275 + 2.3 × INT | 310 + 2.35 × INT | 14 / 70 |
| ★ Doom Brand | Brand an enemy for 10 s: the first hit (attack or spell) from each different allied hero deals bonus damage | +50 + 0.45 × INT per hero, max 4 | +55 + 0.5 × INT, max 5 | 12 / 40 |
| Wail of the Damned | Enemies within 400 flee for a moment and take more damage for 5 s (bosses: only the damage part) | fear 1.5 s, +12 % | 1.75 s, +15 % | 22 / 90 |
| K Scream of Terror | (tier 1, unchanged) | | | |

- Drain Spirit: base `ANcl` unit target (not a channel: the Damned may move but must stay within 750 — positional);
  `AddLightningEx` tether moved every 0.1 s with `MoveLightningEx`; 1 s ticks `Damage.deal` ELEMENTAL then
  `Heal.apply(damned, lowest, dealt)`. Test: 5 ticks; heal goes to the more injured of two allies; walking 800 away
  ends it.
- Doom Brand: marks store `{bonus, heroesSeen}`; `Damage.onAfter` from an allied hero not seen yet → `Damage.deal(damned,
  target, bonus, ELEMENTAL)` (source = the Damned, so his spell power; nested hit is flagged so it does not count as a
  hero hit). Test: 3 heroes hit → 3 bonuses; the same hero twice → 1.
- Wail: `ANcl` no target (Howl of Terror art); fear = every 0.2 s `IssuePointOrder(u, "move", away)` for non-boss
  non-hero enemies (bosses: `Boss` registry check); damage taken bonus in `Damage.onBefore`. Test: creep moves away and
  deals no damage for 1.5 s; takes × 1.12 for 5 s.
- Overlap: Overlord's Soul Siphon heals himself (DPS), Drain Spirit heals allies (support). Inspiration (Shaman tier 1)
  and Wail both raise damage taken; they multiply.
- As built [decision]: Doom Brand's bonus is fixed at the cast (with the Damned's spell power); the Damned's own hits
  count; the cap is 4 / 5 / 6 / 7 / 7 heroes (7 players at most); k 0.45 / 0.50 / ... (the table's L2 is off the curve).
  Drain Spirit heals by what landed; a recast replaces the running drain. Wail: heroes do not flee either (enemy heroes
  do not exist in PvE, and a forced move on one would feel bad in a future PvP mode); a feared unit's attacks deal 0.
  `H023` (a stock Jaina copy) got an empty `uhab` (it had Jaina's learnable skills) and lost its 12312 base mana.

## 5. Missing objects and models

| Profession | Hero | Problem |
|---|---|---|
| Warcrafter | `nchw` | ~~Stock creep renamed~~: hero `H2W0` created (batch A); the gallery still shows `nchw` |
| Fallen | `H000` | ~~No code, no row~~: row and fresh A2F* abilities (batch A); the A04* objects are unused |
| Defender | `H00M` | Has `A04E` (uses B01B/B01C); confirm it is not a learnable `uhab` skill |
| Herald | `H00Q` | Primary attribute must be AGI for this kit (Bard is INT) |
| All 14 | — | Tier-2 mentors (new unit types), quests and books are separate tasks (`handoff.md` item 3) |

New unit types needed by skills: War Banner, Thunder Cloud ward, Storm Totem, Grove Guardian treant, Hawk, a Sanctuary
ward (or effect only). New item types: Tier-2 Book I and II.

## 6. Engine points (verified in game 2026-11-30, `fact_tier2_*`; details in `systems/libs.md`)

- `UnitDeltas` armor / max HP deltas survive item changes and level-ups: yes (Trample, hawk, Bulwark).
- Stock cleave splashes the amount after `BlzSetEventDamage`: **no**, the splash follows the original hit, so Momentum's
  Crushing Blow bonus must be dealt to the cleave targets by script.
- `ReviveHero` while the `Respawn` trigger sleeps: works, and the hero stays at the revive point (Resurrection).
- Immolation with drain 0 set per unit (`Eim2`): stays on (only the activation cost is paid), buff `BEim` readable (Shield Wall, Fallen Stance).
- `GetUnitCurrentOrder` during a Life Drain channel equals `OrderId("drain")`: yes (Soul Siphon).
- Tornado Slow Aura `Aasl` on a player-owned unit slows only enemies: yes (Thunder Cloud).
- `UnitRemoveBuffs(u, false, true)` removes only negative buffs: yes (Rallying Verse).

## 7. Implementation order and effort

New core helpers first (each with plain-Lua tests where pure):

| Helper | Used by | Effort |
|---|---|---|
| `SkillScaling` stat sources `ATK`, `ARMOR`; rows with two number sets (ally/enemy, damage/heal) and per-tier level curves | Dark Strike, Shield Charge, Ambush, Holy Shock, Seal | ~1 h |
| `SkillMarks`: per-target marks/stacks with expiry and owner (Static, Exposed, Doom Brand, Brand of Light, Spirit Bound, souls, Momentum) | 8 skills | ~2 h |
| Line enumeration (units near a segment, sorted) | Earthsplitter, Piercing Shot | ~1 h |
| Dash (slide/arc with pathing stop) | Shield Charge, Spirit Leap, Fall Back | ~1.5 h |
| Zones and summons (ward at a point with timed life and a tick callback; scaled summons) | War Banner, Thunder Cloud, Storm Totem, Sanctuary, Grove Guardian, Hawk | ~2 h |
| `DummyCast` on `h01T` | Elemental Burst (stun), Fall Back (slow) | ~1 h |
| Channel tracker (ticks while the order holds) | Soul Siphon, Resurrection | ~1 h |
| Tracked unit-field deltas (armor, max HP) | Trample, Hawk, Bulwark | ~1 h |
| Tier-2 flow: `inherits`, `granted`, level-0 save, `SkillBooks.skillTier`, two books | all | ~0.5 day |

Then skills, cheapest first:
1. Object data only or almost: Cleave, War Song (+ Crescendo), Arcane Aura, Bulwark, the 8 K skills (no work). ~0.5 day.
2. Existing shapes with small twists: Seal, Holy Shock, Frost Nova, Flamestrike, Thornbind, Barkskin, Hex of Decay,
   Dark Strike, Chain Lightning, Lethal Precision, Blood Pact, Fallen Stance, Shield Wall (without guard). ~1.5 days.
3. Need helpers: Earthsplitter, Piercing Shot, Shield Charge, Spirit Leap, Fall Back, Maul, Spirit Form, Trample,
   Momentum, Doom Brand, Brand of Light, Soul Harvest, Ambush, Storm Shield, Dread Radiance, Lifebloom. ~2.5 days.
4. Riskiest (new interactions with core systems): Shield Wall guard and Spirit Link (damage redistribution, recursion
   guard), Resurrection (Respawn trigger), Soul Siphon (channel), Wellspring refund, Wail fear vs boss AI, summons
   (Grove Guardian, Hawk, Storm Totem, War Banner, Thunder Cloud). ~2 days.

Total ≈ 7–8 working days for 14 professions with autotests (`balance_skill_<code>` per scripted skill, as tier 1),
plus object data. A sensible first slice: one profession per role (Defender, Rider, Sorcerer, Prophet) ≈ 2.5 days.

## 8. Open questions for the owner

1. Kit = 1 tier-1 skill + 3 new; the other two tier-1 skills disappear. OK, or keep two tier-1 skills?
2. Upgraded skill starts at level 2 if its tier-1 parent was ≥ 3, else 1. OK, or full level transfer, or a gold refund?
3. On transition the hero gets the lineage skill and the ★ skill; the other two new skills need Tier-2 Book I, which the
   tier-2 mentor also sells so nobody waits until the level 45+ town. OK, or all four at once?
4. Tier-2 skill levels assumed at hero 40 / 45 / 50 / 55 / 60. What is the level band of the next location and the cap?
5. Sorcerer at × 1.5 (not the Mage's × 2.2) because he has three damage skills — agree?
6. Warcrafter's 4th idea "teaser?" is now Spirit Link (shares damage between linked heroes). Meant something else?
7. Herald becomes AGI (owner table) while the Bard is INT. Confirm.
8. Fallen: reuse Padshii's A04* objects where they fit, or build fresh and delete them?
9. Resurrection on a 120–150 s cooldown changes how deaths in boss fights feel. Keep it?
