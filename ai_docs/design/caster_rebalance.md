# Caster rebalance: short cooldowns, mana as the limiter, Casting Speed that counts (design, 2026-12-09)

Owner request (FIX list): "ребаланс кастеров на маленькие кулдауны способностей + манакост, маленький урон, чтоб был
реальный кастерский экспириенс + эффективность каст спида". Reading: a caster today presses a big skill with a long
cooldown, then auto-attacks until the next one comes back; he wants a caster who casts almost without a break: short
cooldowns, small hits, the mana bar as the thing that runs out, the cast bar as the pacing, so that Casting Speed
(separate from Attack Speed, Lineage 2 style) visibly raises damage per second. Nothing in the repo was changed; the
numbers come from a model script over the live rows and object data (method in 1.1).

---

## 0. Summary

- **One filler per caster.** Each caster class gets one cast-time skill whose cooldown equals its own cast time (set
  per cast by `Cast`, so Casting Speed shortens both). It is pressed back to back, about 23-37 times a minute, and does
  30-45 % of the old per-cast damage. Everything else keeps its numbers. The signatures (Fire Magic, Flamestrike,
  Deception of Death, Earthsplitter, Stream of Light, Holy Nova, ...) and the ultimates stay as they are.
- **Same total damage, same total mana.** Each class's rotation DPS (healing for healers) and its mana per second at
  full rotation stay within ±7 % of today's at every level band (table 3.4). Boss time-to-kill for three players moves
  by less than 3 %; group healing moves by -8 % to +6 % for one healer. Both are inside the ±10 % target.
- **Mana.** The pool still empties after 40-160 s of non-stop casting with typical regeneration, as today, but it now
  drains in a smooth line, one small cost at a time. Out of mana, the caster loses his filler (60-100 % of his
  damage), not one button. Regeneration gear and elixirs keep the line going.
- **Casting Speed.** Today +25 % Casting Speed adds 0-2 % DPS (the vault's own note). After the change it adds
  +8-16 % DPS and +5-10 % mana per second. A cap of 50 % is added.
- **10 skills change in 9 classes** (tier 1: Mage, Warlock, Shaman, Druid, Enchantress; tier 2: Sorcerer, Overlord,
  The Seer, Keeper, Prophet, who keeps the Enchantress's heal). There is one core change (filler cooldown, speed cap,
  a lock on crowd control) and one rebase (Frost Nova `AUfn` → `ANcl`).

---

## 1. Today

### 1.1 Method and assumptions

Everything is computed by a model script (kept out of the repo). It reads the `SkillScaling.ROWS` formulas and the
cooldown and mana of every skill from `war3map.w3a` (read with `objedit get`; an absent field means the base object's
value: Elemental Burst L1 mana 90 from `AHtc`, Magic of the Forest L4 mana 75 from `ANab`).

| Hero level | Skill levels | INT (template + items) | Spell / Heal Power | Spell crit | Casting Speed (items) | Mana pool | MP/s (typical) |
|---|---|---|---|---|---|---|---|
| 10 (tier 1) | L1 | 30 + 10 = 40 | 5 % | 0 | 0 | 250 | 2.2 |
| 25 (tier 1) | L3 | 45 + 25 = 70 | 10 % | 3 % x1.5 | 5 % | 450 | 5.1 |
| 40 (tier 2, fresh) | L1 (U skill L2, K skill L5) | 79 + 40 = 119 | 20 % | 10 % x1.8 | 10 % | 745 | 10.8 |
| 55 (tier 2) | L4 (K skill L5) | 102 + 55 = 157 | 25 % | 15 % x1.8 | 15 % | 985 | 16.2 |

- INT: the stat template (`heroes.md` "Hero stats") plus about one item INT per level (`design/item_refactor_2.md` 2.2).
  Pool: 5 x INT, plus 50-200 from item Mana lines.
- MP/s: (0.01 + 0.04 x INT) x (1 + one normal Mana Regeneration line of the band: +37 / 82 / 127 / 157 %). The best
  regeneration kits reach 18 MP/s at 35 (Mage) and 37.7 MP/s at 55 (Sorcerer) (`item_refactor_2.md` 2.5).
- Skill levels: L3 at hero level 25 follows the vault's balance model. Tier-2 skills are L1 at 40 and L4 at 55.
- Rotation: every skill is cast whenever its cooldown is ready. A cast-time skill occupies the hero for cast point +
  cast time / (1 + Casting Speed) + one 0.05 s tick; an instant one for cast point + 0.2 s. The hero's cast points
  (`design/hero_attack_data.md`): Mage 0.5, Warlock 0.3, Shaman 0.6, Druid 0.7, Enchantress 0.45, Sorcerer 0.3,
  Overlord 0.5, The Seer 0.3, Keeper 0.5, Prophet 0.3. The time left over goes to auto-attacks at 85 % efficiency:
  (5 + 0.5 x INT) per swing, 2.2-2.3 s cooldown sped up by AGI.
- Values are single-target expected values with Spell Power and spell crit. DoT and HoT ticks never crit. Thermal
  Shock is counted the way a player who uses it would get it. The Seer's totem echo is counted at 50 % uptime and
  Earthsplitter at 2.5 Static on average. Holy Nova and Sanctuary count 3 injured allies.
- "180 s DPS" is the boss-fight number: the share of skill casts the mana can feed over 180 s,
  min(1, (pool + 180 x regen) / (180 x spend)), with auto-attacks filling the rest.

### 1.2 Who counts as a caster

| Class | Counted? | Why |
|---|---|---|
| Mage → Sorcerer | **yes**, burst mage | all damage is magic, 89-92 % of it from skills |
| Warlock → Overlord | **yes**, DoT and drain | the same |
| Shaman → The Seer | **yes**, lightning / zone control | the nuke is the Shaman's only damage skill; the Seer is a full caster |
| Druid → Keeper | **yes**, healer-caster hybrid | a cast nuke plus HoTs; the Keeper heals by damaging |
| Enchantress → Prophet | **yes**, direct healer | cast heals (Magic of Light is the Prophet's kept skill) |
| Elfie, Elf (base heroes, levels 1-9) | no, unchanged | tutorial heroes with two skills and a 55-80 mana pool; open question 7 |
| Cursed → Damned, Shaman → Warcrafter | no, unchanged | supports with instant kits (debuffs, zones, a tether), no cast-time skill; their pacing is not the complaint. Open question 7 |
| Paladin | no | a melee hybrid paced by auto-attacks, instant kit |
| Bard → Herald | no | INT stat but a physical melee kit |

### 1.3 Per class and skill, today

"v/cast" is the expected damage (healing for heals) per cast at that band. "/min" is casts per minute at full rotation.
Mana is listed L1..L5. "Share" is the part of the class's DPS that comes from skills.

**Mage** (`H00H`; A018 Regeneration of Magic gives +3 % Casting Speed per rank)
| Code | Skill | CD | Cast | Mana L1..L5 | Formula (L1 / L3 / L5) | v/cast @10 | @25 | /min |
|---|---|---|---|---|---|---|---|---|
| A01M | Fire Magic (DoT 3 s) | 8 | 2.0 | 25 / 35 / 45 / 55 / 65 | 105 + 2.2 / 190 + 2.65 / 265 + 2.85 INT | 203 | 413 | 7.5 |
| A01G | Ice Magic (nuke, 10 % slow) | 8 | 1.5 | 20 / 25 / 30 / 35 / 40 | 90 + 2.0 / 170 + 2.35 / 235 + 2.55 | 178 | 373 | 7.5 |
DPS 52 @10 / 107 @25, from skills 91-92 %, auto-attacks 5 / 9. Spend 5.6 / 9.4 MP/s; the pool empties in 73 / 106 s;
180 s DPS 37 / 91.

**Warlock** (`H00J`)
| Code | Skill | CD | Cast | Mana | Formula L1 / L3 / L5 | @10 | @25 | /min |
|---|---|---|---|---|---|---|---|---|
| A01I | Curse (DoT 3 s, slow) | 8 | instant | 20 / 30 / 40 / 50 / 60 | 55 + 1.15 / 100 + 1.35 / 135 + 1.5 | 106 | 214 | 7.5 |
| A01J | Magic of Darkness (nuke, stun 1-1.5 s) | 12 | 2.0 | 25 / 30 / 35 / 40 / 45 | 60 + 1.3 / 105 + 1.5 / 145 + 1.6 | 118 | 234 | 5 |
| A01K | Deception of Death (drain, self-heal) | 12 | instant | 40 / 55 / 70 / 85 / 100 | 70 + 1.45 / 120 + 1.75 / 175 + 1.8 | 134 | 271 | 5 |
DPS 42 / 82, from skills 82-84 %. Spend 7.9 / 13.8 MP/s; the pool empties in 44 / 52 s; 180 s DPS 25 / 53.

**Shaman** (`H00F`)
| Code | Skill | CD | Cast | Mana | Formula L1 / L3 / L5 | @10 | @25 | /min |
|---|---|---|---|---|---|---|---|---|
| A00T | Lightning Strike (nuke) | 7 | 1.5 | 20 / 25 / 30 / 35 / 40 | 55 + 1.15 / 100 + 1.35 / 135 + 1.5 | 106 | 217 | 8.6 |
| A01R | Combat Balance (HoT 10 s) | 15 | instant | 20..40 | 65 + 1.45 / 125 + 1.75 / 180 + 1.95 | heal 129 | 272 | 4 |
| A017 | Inspiration (+10..18 % damage taken, 8 s) | 16 | instant | 15..35 | object data | | | 3.8 |
DPS 21 / 42, from skills 71-74 %. HPS 9 / 18. Spend 5.1 / 7.8 MP/s; the pool empties in 86 / 165 s.

**Druid** (`H00G`)
| Code | Skill | CD | Cast | Mana | Formula L1 / L3 / L5 | @10 | @25 | /min |
|---|---|---|---|---|---|---|---|---|
| A00R | Regeneration (HoT 7 s) | 12 | instant | 30 / 40 / 50 / 65 / 80 | 90 + 1.9 / 155 + 2.3 / 225 + 2.45 | heal 174 | 348 | 5 |
| A01H | Storm Magic (nuke, stun 1-1.5 s) | 9 | 1.5 | 25 / 30 / 35 / 40 / 45 | 45 + 1.0 / 85 + 1.2 / 120 + 1.35 | 89 | 189 | 6.7 |
| A00W | Magic of the Forest (DoT 5 s) | 15 | instant | 45 / 55 / 65 / 75 / 85 | 85 + 1.8 / 150 + 2.25 / 225 + 2.5 | 165 | 338 | 4 |
DPS 27 / 55, from skills 76-80 %. HPS 15 / 29. Spend 8.3 / 12.4 MP/s; the pool empties in 41 / 62 s.

**Enchantress** (`H00E`)
| Code | Skill | CD | Cast | Mana | Formula L1 / L3 / L5 | @10 | @25 | /min |
|---|---|---|---|---|---|---|---|---|
| A016 | Magic of Light (heal) | 5 | 1.5 | 15 / 20 / 25 / 30 / 35 | 45 + 0.95 / 80 + 1.15 / 110 + 1.25 | 87 | 179 | 12 |
| A01O | Stream of Light (chain heal, 3 targets, sum) | 10 | 2.0 | 40 / 45 / 50 / 55 / 60 | 85 + 1.95 / 160 + 2.3 / 225 + 2.45 | 171 | 358 | 6 |
| A01P | Magical Gift (buff) | 20 | instant | 30..70 | object data | | | 3 |
HPS 35 / 72 at full rotation, split half and half between the two heals. Spend 8.5 / 12.5 MP/s; the pool empties in
40 / 61 s.

**Sorcerer** (`H00U`; Flamestrike is the U skill, L2 at 40)
| Code | Skill | CD | Cast | Mana | Formula (L1) | @40 | @55 | /min |
|---|---|---|---|---|---|---|---|---|
| A2S1 | Flamestrike (point AoE + 3 s burn, Thermal Shock x1.3) | 10 | 1.5 | 80 / 90 / 100 / 110 / 120 | 140 + 1.2 INT; burn 80 + 0.65 | 720 | 1026 | 6 |
| A2S2 | Elemental Burst (PBAoE, spends the attunement) | 14 | instant | 90 / 100 / 110 / 120 / 130 | 200 + 1.65 | 642 | 967 | 4.3 |
| A2S3 | Frost Nova (target x1.5, splash 250, slow 3 s) | 9 | instant | 70 / 80 / 90 / 100 / 110 | 130 + 1.05 | 570 | 878 | 6.7 |
DPS 204 / 302, from skills 89 %. Spend 23.2 / 30.7 MP/s; the pool empties in 60 / 68 s; 180 s DPS 143 / 226.

**Overlord** (`H003`; Curse is the K skill at L5)
| Code | Skill | CD | Cast | Mana | Formula (L1) | @40 | @55 | /min |
|---|---|---|---|---|---|---|---|---|
| A01I | Curse | 8 | instant | 60 (L5) | 135 + 1.5 (L5) | 376 | 463 | 7.5 |
| A2O1 | Soul Siphon (channel 4 s, 8 ticks, heals 40 %) | 12 | 4.25 channel | 80 / 90 / 100 / 110 / 120 | 285 + 2.35 | 678 | 978 | 5 |
| A2O2 | Hex of Decay (12 s DoT, a recast restarts it) | 10 | instant | 60 / 70 / 80 / 90 / 100 | 275 + 2.3 | 549 per 10 s | 791 | 6 |
| A2O3 | Dread Radiance (pulse within 300) | passive | | | 10 + 0.08 per s | 12/s at half uptime | 19/s | |
DPS 184 / 257, from skills 92 %. Spend 20.2 / 25.7 MP/s; the pool empties in 80 / 104 s.

**The Seer** (`H00S`; Chain Lightning is the U skill)
| Code | Skill | CD | Cast | Mana | Formula (L1) | @40 | @55 | /min |
|---|---|---|---|---|---|---|---|---|
| A2E1 | Chain Lightning (2-4 bounces, -25 % each; totem echo 50 %) | 8 | 1.5 | 50 / 55 / 60 / 65 / 70 | 220 + 1.85 | 763 | 1075 | 7.5 |
| A2E2 | Earthsplitter (line, stun 0.75 s, x(1 + 0.2 per Static)) | 12 | instant | 75..115 | 170 + 1.4 | 654 | 994 | 5 |
| A2E3 | Storm Shield (ally zone, 8 s) | 15 | instant | 60 | 10 + 0.08 per s | 187 | 303 | 4 |
| A2E4 | Storm Totem (15 s, zap every 1.5 s) | 30 | instant | 90 | 20 + 0.15 per zap | 454 | 737 | 2 |
DPS 199 / 293, from skills 89-90 %. Spend 20.1 / 23.9 MP/s; the pool empties in 80 / 128 s.

**Keeper** (`H00T`; Lifebloom is the U skill)
| Code | Skill | CD | Cast | Mana | Formula (L1) | @40 | @55 | /min |
|---|---|---|---|---|---|---|---|---|
| A2K1 | Lifebloom (HoT stack 8 s + bloom) | 4 | instant | 40..60 | 105 + 0.85; bloom 50 + 0.4 | heal 413 | 589 | 15 |
| A2K5 | Insect Swarm (DoT 6 s, silence 2 s) | 12 | instant | 70 | 180 + 1.5 | 430 | 630 | 5 |
| A2K3 | Thornbind (nuke, root 2 s, 50 % heals the most injured hero) | 10 | 1.5 | 55 / 60 / 65 / 70 / 75 | 195 + 1.65 | 507 | 767 | 6 |
| A2K4 | Barkskin | 18 | instant | 50 | | | | 3.3 |
DPS 104 / 153, HPS 129 / 186. Spend 25.4 / 29.4 MP/s; the pool empties in 51 / 75 s.

**Prophet** (`H00V`; Magic of Light is the K skill at L5)
| Code | Skill | CD | Cast | Mana | Formula | @40 | @55 | /min |
|---|---|---|---|---|---|---|---|---|
| A016 | Magic of Light | 5 | 1.5 | 35 (L5) | 110 + 1.25 | 335 | 429 | 12 |
| A2P4 | Holy Nova (heal per injured ally within 450, plus damage) | 9 | instant | 70 | heal 120 + 1.0, damage 80 + 0.7 | 929 (3 allies) | 1451 | 6.7 |
| A2P1 | Sanctuary (6 s zone) | 20 | instant | 110 | 20 + 0.2 per s per ally | 946 | 1503 | 3 |
| A2P2 | Wellspring (mana buff, refunds the next spell) | 25 | instant | 50 | | | | 2.4 |
HPS 218 / 322. Spend 22.3 / 22.3 MP/s; the pool empties in 65 / 161 s.

**Base heroes** (unchanged by this design): Elfie A000 Weak healing and A001 Magical strike, `(INT + 10 x level) x
(1 + power)`, cast 1.0, CD 8, mana 8 / 9 / 10 / 12 / 15. Elf A003 Nature Strike, `(STR + AGI + INT) x (0.8 + 0.2 x
level)`, cast 1.0, CD 8, mana 15..23.

### 1.4 What this says

- Every caster gets 80-92 % of its damage from skills, but its hero holds a cast only 26-56 % of the time (load
  0.26-0.56). The rest is auto-attacks worth 5-30 DPS: the "big hit, then hit with the stick" the owner described.
- Casting Speed: the cooldowns gate everything, so +25 % Casting Speed moves DPS by 0.0-1.8 % (model, all ten
  classes). This matches the vault note "20 % Casting Speed gives a mage 1-2 %".
- Mana already limits long fights. With typical regeneration the pool empties at full rotation in 40-165 s. Over a
  180 s fight the mana feeds 42-97 % of the skill casts (Warlock and Druid lowest, Shaman and Prophet highest).
- **Physical anchor.** The design curve for the physical auto-attack at 50 % VP is 2.5L + 5 = 30 / 67 / 105 / 142 at
  10 / 25 / 40 / 55; with the skill share (nuke 0.35 of auto DPS per second of cooldown) it is about 40 / 90 / 140 /
  190. Measured best kits (`item_refactor_2.md` 5): Berserk 155 at 35 and 351 at 55, Herald 446 at 55, Archer 136 at
  35. The pure casters sit at 1.1-1.5x the typical physical number in rotation and at 0.9-1.2x it over 180 s. That is
  the ratio the 2026-11-30 bench tuned (Mage creep TTK 3.1 s vs Berserk 5-10 s). **This design keeps it**: no class
  becomes stronger overall, only differently paced.

---

## 2. Target model

### 2.1 Rotation feel

| Role in the kit | Rule | Who |
|---|---|---|
| **Filler** | cast time 1.5 s (1.75 for the Warlock, a 4 s channel for the Overlord); **cooldown = its own cast time after Casting Speed**, so it is ready the moment it lands; small damage; small mana; no hard crowd control on every cast | Ice Magic, Magic of Darkness, Lightning Strike, Storm Magic, Magic of Light, Frost Nova, Soul Siphon, Chain Lightning, Thornbind |
| **Procs / utility** (1-2) | instant, 4-15 s cooldowns, unchanged | Curse, Hex, Elemental Burst, Insect Swarm, Lifebloom, HoTs, Storm Shield, Totem, Inspiration |
| **Signature** (1) | the long-cooldown big hit or big heal, **unchanged** | Fire Magic, Flamestrike, Deception of Death, Earthsplitter, Magic of the Forest, Stream of Light, Holy Nova |
| Ultimate | unchanged | Meteor, Plague Nova, Maelstrom, Grove Guardian, Resurrection |

What a fight looks like at 55, Sorcerer: Frost Nova, Frost Nova, Flamestrike (lands with Thermal Shock on the chilled
target), Frost Nova (x1.3 on the burning target), Elemental Burst (Fire: the burn, or Frost: the stun, whichever
attunement the last cast left), Frost Nova, ... About 30 Frost Novas a minute, a cast bar always running, and the
mana bar dropping 31 MP a second against 16 of regeneration.

Each caster keeps its identity:
- **Mage**: frost filler with a permanent 10 % slow, fire as the signature.
- **Sorcerer**: Thermal Shock now happens inside the rotation instead of once per 9 s.
- **Warlock**: a dark bolt filler, the instant Curse and drain as before.
- **Overlord**: the filler is a drain channel he keeps up; Hex and Curse stay DoTs that he keeps rolling.
- **Shaman / Seer**: lightning spam that stacks Static; the Static payoff (Earthsplitter) is the signature.
- **Druid**: the storm bolt filler.
- **Keeper**: heals by damaging, all the time.
- **Enchantress / Prophet**: a small single-target heal spammed, with the group heals still on cooldowns.
No skill is a copy of another: the fillers differ in what rides on them (slow, stun lock, Static, chill, self-heal,
ally heal) and the kits around them are unchanged.

### 2.2 Damage budget

- **Rule**: per class and band, the new rotation DPS (HPS for Enchantress and Prophet) equals today's rotation DPS
  including the auto-attacks it gives up: `filler damage per cast = (today's DPS − DPS of the unchanged skills) /
  filler casts per second`. Filler casts per second = (1 − time share of the other skills) / (cast point + cast time /
  (1 + Casting Speed) + 0.025).
- The filler row is **today's row x one factor s** (flat to 5, k to 0.05: the `SkillScaling` convention). Its level
  curve stays as designed; s is the mean of the bands' solutions (the bands agree within ±0.03).
- Result (table 3.4): rotation DPS within -7 % .. +4 % of today, 180 s DPS within -6 % .. +2 %. Ice Magic at 25 drops
  from 373 to 152 per cast; Chain Lightning at 55 from 1075 to 300.

| Level | Physical anchor (typical) | Caster DPS today, range of the five DPS classes | After |
|---|---|---|---|
| 10 | ~40 | 21-52 | 20-50 |
| 25 | ~90 | 42-107 | 42-111 |
| 40 | ~140 | 104-204 | 101-204 |
| 55 | ~190 (best kits 351-446) | 153-302 | 155-310 |

### 2.3 Mana economy

- **Rule**: full-rotation mana per second stays at today's value (±8 %). Since the pool and regeneration are unchanged,
  the share of a 180 s fight the mana can feed stays the same, so boss time-to-kill stays. Filler mana per cast =
  (today's MP/s − MP/s of the unchanged skills) / filler casts per second. Signature costs do not move.
- The pool empties at full rotation (typical regeneration) in:

| Class | @10 / @25 or @40 / @55, today → after |
|---|---|
| Mage | 73 → 74 s / 106 → 102 s |
| Warlock | 44 → 43 / 52 → 51 |
| Shaman | 86 → 83 / 165 → 160 |
| Druid | 41 → 39 / 62 → 61 |
| Enchantress | 40 → 43 / 61 → 68 |
| Sorcerer | 60 → 59 / 68 → 65 |
| Overlord | 80 → 81 / 104 → 102 |
| The Seer | 80 → 84 / 128 → 133 |
| Keeper | 51 → 52 / 75 → 74 |
| Prophet | 65 → 57 / 161 → 124 |

- What is different is the shape. The drain is continuous (23-37 small costs a minute instead of 10-15 large ones), so
  the bar visibly runs down. Out of mana the caster loses the filler, which is 40-100 % of his damage. He has three
  answers: stop and auto-attack, cast only the signature on its cooldown, or drink.
- **Regeneration gear** now buys minutes. A typical normal line covers 35-70 % of the full rotation. The best kits
  (Sorcerer 37.7 MP/s at 55, Mage 18 at 35) still sustain the full rotation indefinitely (120 %, 190 %), as decided in
  item refactor 2.
- **Elixirs**: Mana III (240, Frozen Valley) adds about 19 s of full rotation at 40; Mana IV (400) about 26 s at 55
  (net drain 12.6 / 15.2 MP/s). Using one breaks a running cast (probe P6), so the player drinks between two casts;
  the elixir has no cast time, so this costs one cast point.
- **Efficiency**: the filler gets 8-20 damage per mana, the signatures 5-21. The filler often comes out more
  efficient, because it inherits the mana-free auto-attack budget. A tilt the other way is open question 4.

### 2.4 Casting Speed

- The filler is limited only by its cast, so its rate is `1 / (cast point + T / (1 + CS))`. Without the cast point,
  +x % Casting Speed would be exactly +x % filler DPS; the cast point (0.3-0.7 s, never scaled today) dilutes it.
  Filler DPS gain = `(cp + T) / (cp + T / (1 + CS)) − 1`: Mage at +25 % gives +17.6 % filler DPS (not +25 %).
- Class DPS (the filler is 40-100 % of it). The Mage row includes Regeneration of Magic rank 3 (+9 %) in every
  column. "cp scaled" is the option where the cast point also shrinks (open question 2):

| Class | CS 0 | +10 % | +25 % | +50 % (cap) | +25 %, cp scaled | MP/s at 0 → 50 % |
|---|---|---|---|---|---|---|
| Mage @25 | 108 | +5 % | +12 % | +22 % | +19 % | 9.3 → 10.9 |
| Warlock @25 | 82 | +3 % | +8 % | +16 % | +11 % | 13.8 → 14.9 |
| Shaman @25 | 41 | +7 % | +16 % | +31 % | +27 % | 7.8 → 9.1 |
| Druid @25 | 57 | +4 % | +9 % | +17 % | +17 % | 12.4 → 13.5 |
| Enchantress @25 (HPS) | 64 | +4 % | +11 % | +21 % | +15 % | 11.5 → 13.4 |
| Sorcerer @55 | 292 | +4 % | +10 % | +19 % | +13 % | 29.9 → 34.6 |
| Overlord @55 | 244 | +3 % | +8 % | +15 % | +11 % | 24.8 → 28.3 |
| The Seer @55 | 277 | +4 % | +11 % | +20 % | +14 % | 22.7 → 25.3 |
| Keeper @55 | 145 | +5 % | +11 % | +21 % | +20 % | 28.8 → 31.0 |
| Prophet @55 (HPS) | 331 | +2 % | +6 % | +11 % | +7 % | 23.2 → 26.1 |

  Today the +25 % column reads +0.0 .. +1.8 % for every class.
- Casting Speed also spends mana faster (+5-10 % MP/s at +25 %). That gives the stat a natural cost: Spell Power
  makes each cast stronger, Casting Speed makes the caster cast more and empty the pool sooner, and regeneration keeps
  him casting. These are three real choices for a caster's item slots.
- **Cap** (new, Lua): `Cast.SPEED_CAP = 0.50`, applied in `Cast.timeFor`. Today nothing caps the stat: two Askara's
  Hushwands give 70 %, plus Regeneration of Magic 15 %. At 50 % a 1.5 s filler takes 1.0 s. The tick quantisation
  (0.05 s) and the network latency of a player's key press (open question 3) make faster casts pointless.
- **Item price** (item task, not this one): Casting Speed costs 2 VP per 1 % because "it gives a mage 1-2 %". After
  this change 1 % is worth about 0.3-0.6 % DPS, against 1 % Spell Power = 1 % damage at 10 VP. Recommended price: 5 VP
  per 1 % (open question 5). Until then the stat is underpriced; the best kits carry 24 % (35 % on the signature wand).

### 2.5 Healers

- Magic of Light becomes the healers' filler: a small heal every 1.6-2.0 s (0.45x today's per cast). The group heals
  keep their cooldowns: Stream of Light 10 s, Holy Nova 9 s, Sanctuary 20 s, Grove Guardian, and Lifebloom (already a
  4 s instant). The filler only ever heals one target, so group healing does not get trivial.
- One row, two heroes: A016 is the Enchantress's skill and the Prophet's kept skill. The Prophet has more free time
  (instant group heals), so one factor gives the Enchantress -8 % HPS at full rotation and the Prophet +5 / +6 %.
  Both are within ±10 %. Over 180 s with mana limits the Enchantress comes out at -7 % (level 10) / -2 % (level 25)
  and the Prophet at -1 % / -2 % (open question 6).
- Small frequent heals overheal less than one big heal every 5 s. Effective healing on a tank rises a little above the
  raw HPS; not modelled, estimated at under +5 %.
- Keeper: the Thornbind filler takes a larger share of his damage, so its ally heal (`Keeper.THORN_SHARE`) goes from
  50 % to 40 % of the damage dealt, which keeps his HPS at 129 / 188 (today 129 / 186).

### 2.6 Boss fights for three players

Bosses are tuned for 90-180 s at three players (`boss_mechanics.md`). Per class, 180 s DPS changes by -6 % .. +2 %
(Shaman at 10 is -6 %; every tier-2 class is -2 % .. +2 %). For a party of tank + physical + caster, where the caster
deals 35-50 % of the damage, group DPS moves by at most ±1-3 %. With two casters it moves by at most ±4 %. Group HPS
with one healer moves by -8 % (Enchantress) to +6 % (Prophet) at full rotation, and by -7 % .. -1 % over 180 s.
Everything is inside the ±10 % target. The bench (`prepare --bench`) re-measures it after the build (section 4.3).

---

## 3. Proposed

Change kinds: **O** = object data (`war3map.w3a` field), **L** = Lua (`skill_scaling.lua` row or the module named),
**T** = tooltip (`aub1` per level, `war3map.wts`).

### 3.1 Core (Lua, `src/core/cast.lua`, `src/core/spells.lua`)

| # | Change | Where | Notes |
|---|---|---|---|
| C1 | **Filler cooldown**: a `Cast` definition with `filler = true` restarts its cooldown at `Cast.begin` to the cast's own effective time, `BlzStartUnitAbilityCooldown(caster, id, time)` (time after Casting Speed and the cap). An interrupt still ends it (`BlzEndUnitAbilityCooldown`, as today) | `cast.lua` `Cast.begin`; `SkillScaling` rows carry `filler = true`; `profession_skills.lua` passes it in `opts` like `castTime` | The engine starts the object cooldown at the effect, before the handlers (probe P3). Pressing the filler again during its cast is refused by the engine, and the refusal does not break the hold (P2: "the same order while its cooldown runs"). Needs probe F1 |
| C2 | **Casting Speed cap** `Cast.SPEED_CAP = 0.50` in `Cast.timeFor`; the stat panel shows the capped value with "(cap 50 %)" when above | `cast.lua`, `stat_panel_rules.lua` | |
| C3 | **Crowd-control lock**: a filler's stun, root or slow lands on a target only if this caster's filler did not stun or root it in the last `FILLER_CC_LOCK` 10 s (mark `filler_cc`, owner = caster) | `profession_skills.lua` (`show` before `DummyCast`), `keeper.lua` | Magic of Darkness and Storm Magic would otherwise stun every 2 s, Thornbind root every 1.9 s. The 10 % Ice Magic slow is not locked (soft). Bosses that ignore stuns are unaffected |
| C4 | `Overlord.SIPHON_STEP` = 0.5 / (1 + Casting Speed, capped), read at the channel start; the Overlord is ordered to `stop` after the 8th tick; cooldown restarted to 8 x step (C1's call, not a `Cast` skill) | `overlord.lua` | The channel becomes a filler that Casting Speed shortens. `adur` 4.25 stays as the hold's upper bound |
| C5 | Wellspring refund: "the first spell" becomes "every spell within the 10 s, up to 150 / 200 mana in total" (`Spells.onCast`, as today) | `prophet.lua` | With fillers the first spell is a 7-16 mana Magic of Light, which would make Wellspring worthless. The budget is unchanged |

### 3.2 Skills

Rows are L1 / L2 / L3 / L4 / L5. "CD = cast" means object `acdn` = the base cast time (a fallback if C1 fails) and C1
at runtime.

**Mage**
| Skill | Field | Old | New | Kind |
|---|---|---|---|---|
| A01G Ice Magic (filler) | cooldown | 8 | **1.5 = cast** (C1) | O `acdn` x5, L |
| | cast time | 1.5 | 1.5 | — |
| | mana | 20 / 25 / 30 / 35 / 40 | **7 / 8 / 10 / 12 / 13** | O `amcs` |
| | flat | 90 / 125 / 170 / 200 / 235 | **35 / 50 / 70 / 80 / 95** | L row |
| | k (INT) | 2.0 / 2.2 / 2.35 / 2.4 / 2.55 | **0.8 / 0.9 / 0.95 / 0.95 / 1.0** | L row |
| | slow 10 % 1.5 s (dummy A3E4) | every cast | every cast (not locked) | — |
| A01M Fire Magic (signature) | — | unchanged | unchanged | — |
| A018 Regeneration of Magic | — | +3..15 % Casting Speed | unchanged (now worth +5-10 % DPS at rank 5) | — |

**Warlock** (A01I Curse is also the Overlord's K skill: unchanged for both)
| Skill | Field | Old | New | Kind |
|---|---|---|---|---|
| A01J Magic of Darkness (filler) | cooldown | 12 | **1.75 = cast** | O, L |
| | cast time | 2.0 | **1.75** | L row `castTime` |
| | mana | 25 / 30 / 35 / 40 / 45 | **5 / 6 / 7 / 8 / 9** | O |
| | flat | 60 / 85 / 105 / 130 / 145 | **20 / 30 / 35 / 45 / 50** | L |
| | k | 1.3 / 1.45 / 1.5 / 1.6 / 1.6 | **0.45 / 0.5 / 0.5 / 0.55 / 0.55** | L |
| | stun 1 / 1 / 1.25 / 1.25 / 1.5 s (dummy A3E2) | every cast | **once per target per 10 s** (C3) | L |
| A01I Curse, A01K Deception of Death | — | unchanged | unchanged | — |

**Shaman**
| Skill | Field | Old | New | Kind |
|---|---|---|---|---|
| A00T Lightning Strike (filler) | cooldown | 7 | **1.5 = cast** | O, L |
| | mana | 20 / 25 / 30 / 35 / 40 | **7 / 8 / 10 / 12 / 13** | O |
| | flat | 55 / 75 / 100 / 120 / 135 | **25 / 35 / 45 / 55 / 60** | L |
| | k | 1.15 / 1.3 / 1.35 / 1.45 / 1.5 | **0.5 / 0.6 / 0.6 / 0.65 / 0.7** | L |
| A01R, A017 | — | unchanged | unchanged | — |

**Druid**
| Skill | Field | Old | New | Kind |
|---|---|---|---|---|
| A01H Storm Magic (filler) | cooldown | 9 | **1.5 = cast** | O, L |
| | mana | 25 / 30 / 35 / 40 / 45 | **8 / 9 / 10 / 12 / 14** | O |
| | flat | 45 / 70 / 85 / 105 / 120 | **20 / 30 / 40 / 45 / 55** | L |
| | k | 1.0 / 1.15 / 1.2 / 1.3 / 1.35 | **0.45 / 0.5 / 0.55 / 0.6 / 0.6** | L |
| | stun 1 / 1 / 1.5 / 1.5 / 1.5 s (dummy A3E3) | every cast | **once per target per 10 s** (C3) | L |
| A00R, A00W | — | unchanged | unchanged | — |

**Enchantress and Prophet** (one row)
| Skill | Field | Old | New | Kind |
|---|---|---|---|---|
| A016 Magic of Light (filler heal) | cooldown | 5 | **1.5 = cast** | O, L |
| | mana | 15 / 20 / 25 / 30 / 35 | **7 / 9 / 11 / 14 / 16** | O |
| | flat | 45 / 60 / 80 / 95 / 110 | **20 / 25 / 35 / 45 / 50** | L |
| | k | 0.95 / 1.1 / 1.15 / 1.2 / 1.25 | **0.45 / 0.5 / 0.5 / 0.55 / 0.55** | L |
| A01O Stream of Light, A01P, A2P1, A2P4, A2P3 | — | unchanged | unchanged | — |
| A2P2 Wellspring | refund | first spell, max 150 / 200 | every spell in 10 s, max 150 / 200 total | L (C5) |

**Sorcerer**
| Skill | Field | Old | New | Kind |
|---|---|---|---|---|
| A2S3 Frost Nova (filler) | base | `AUfn` instant | **`ANcl` unit target, cast 1.5 s** (`objedit rebase`, the cast-time step 5 recipe: every value the old base gave by default written out, `Ncl2` 1, `Ncl5` 0, `Ncl6` `frostnova`, art fields empty) | O |
| | slow 3 s and nova art | stock `AUfn` | `DummyCast` of a new **A3E6** (`AUfn` copy, damage 0, made before the rebase, like A3E1-A3E5) at the finish | O, L |
| | cooldown | 9 | **1.5 = cast** | O, L |
| | mana | 70 / 80 / 90 / 100 / 110 | **17 / 19 / 22 / 24 / 26** | O |
| | flat (row is tier-2 curve, so written as a list) | 130 / 145 / 160 / 175 / 190 | **45 / 50 / 55 / 60 / 65** | L |
| | k | 1.05 / 1.1 / 1.15 / 1.2 / 1.25 | **0.35 / 0.35 / 0.4 / 0.4 / 0.4** | L |
| | main target / splash within 250 | x1.5 / x1.0 | x1.5 / **x0.7** (`Sorcerer.NOVA_SPLASH`, new) | L `sorcerer.lua` |
| | `castTime`, `label` | — | 1.5, "Frost Nova" | L row |
| A2S1, A2S2, A2S4, A2S5 | — | unchanged | unchanged | — |

The splash factor keeps pack damage at today's level: 4.3 fillers per 9 s x 0.33 x 0.7 ≈ the old single splash per
9 s. Thermal Shock and the 4.5 s chill are unchanged: a Flamestrike ordered right after a Frost Nova lands at cast
point 0.3 + 1.5 + 0.8 = 2.6 s, inside the chill.

**Overlord**
| Skill | Field | Old | New | Kind |
|---|---|---|---|---|
| A2O1 Soul Siphon (filler channel) | cooldown | 12 | **4.0 = channel** (C1 call in C4) | O, L |
| | channel | 8 ticks x 0.5 s | 8 ticks x 0.5 / (1 + CS) s, then `stop` | L (C4) |
| | mana | 80 / 90 / 100 / 110 / 120 | **32 / 36 / 40 / 44 / 48** | O |
| | flat | 285 / 320 / 355 / 390 / 420 | **145 / 160 / 180 / 195 / 210** | L |
| | k | 2.35 / 2.4 / 2.45 / 2.5 / 2.55 | **1.2 / 1.2 / 1.25 / 1.25 / 1.3** | L |
| | self-heal 40 % of each tick | | unchanged (Siphon's self-heal rises with its DPS share, +25 %; open question 8) | — |
| A01I, A2O2, A2O3, A2O4 | — | unchanged | unchanged | — |

**The Seer**
| Skill | Field | Old | New | Kind |
|---|---|---|---|---|
| A2E1 Chain Lightning (filler) | cooldown | 8 | **1.5 = cast** | O, L |
| | mana | 50 / 55 / 60 / 65 / 70 | **11 / 12 / 13 / 14 / 15** | O |
| | flat | 220 / 245 / 275 / 300 / 325 | **60 / 70 / 75 / 85 / 90** | L |
| | k | 1.85 / 1.9 / 1.95 / 2.0 / 2.05 | **0.5 / 0.55 / 0.55 / 0.55 / 0.55** | L |
| | bounce falloff | 25 % | **30 %** (`Seer.FALLOFF`) | L `seer.lua` |
| | Static per hit, totem echo 50 % | | unchanged (Static now sits at 3: Earthsplitter's x1.6 is the normal case) | — |
| A2E2..A2E5 | — | unchanged | unchanged | — |

With the 30 % falloff the bounce damage per second is +9 % over today's (filler casts x 0.28 x 1.19 against 1.31).

**Keeper**
| Skill | Field | Old | New | Kind |
|---|---|---|---|---|
| A2K3 Thornbind (filler) | cooldown | 10 | **1.5 = cast** | O, L |
| | mana | 55 / 60 / 65 / 70 / 75 | **14 / 16 / 17 / 18 / 20** | O |
| | flat | 195 / 220 / 240 / 265 / 290 | **65 / 75 / 80 / 90 / 100** | L |
| | k | 1.65 / 1.7 / 1.75 / 1.8 / 1.85 | **0.55 / 0.6 / 0.6 / 0.6 / 0.65** | L |
| | root 2 s (dummy A3D1) | every cast | **once per target per 10 s** (C3) | L |
| | ally heal | 50 % of damage | **40 %** (`Keeper.THORN_SHARE`) | L `keeper.lua` |
| A2K1, A2K5, A2K4, A2K2 | — | unchanged | unchanged | — |

Tier-2 rows that are written as one L1 number today (A2S3, A2O1, A2E1, A2K3) become five-entry lists. The new values
do not follow the tier-2 curve rule, because they are today's curve times s, rounded. `SkillScaling.compile` accepts
lists already.

### 3.3 Tooltips (T)

Per level `aub1` of A01G, A01J, A00T, A01H, A016, A2S3, A2O1, A2E1, A2K3:
- The new formula numbers.
- The cooldown line becomes "Cooldown: equal to the cast time." (it is not a fixed number any more).
- A01J and A2S3 change the cast time line. A2S3 gains the line "Cast time |cffffcc001.5|r s." before the cooldown line.
- A01J / A01H: "Stuns the target for X s (once every 10 s per target)."; A2K3: "roots ... (once every 10 s per
  target)", "heals the most injured ally for |cffffcc0040%|r of the damage".
- A2S3: "nearby enemies take |cffffcc0070%|r".
- A2O1: "8 pulses over |cffffcc004|r s; Casting Speed makes the channel faster."
- A2E1: "each bounce |cffffcc0030%|r weaker".
- A2P2: "spells cast in the next 10 s cost no mana, up to 150 / 200".

The `balance` autotest searches tooltips for the `flat + k x STAT` text, so the numbers must match the rows. After the
build run `tools/vault_export.py` (skill blocks in the vault) and add a changelog line.

### 3.4 Before / after per class (model; DPS for damage classes, HPS for healers)

| Class | Band | Rotation DPS (HPS) | MP/s | Pool empty | 180 s DPS | Filler: per cast, every, casts/min |
|---|---|---|---|---|---|---|
| Mage | 10 / 25 | 52 → 50 (-5 %) / 107 → 111 (+3 %) | 5.6 → 5.6 / 9.4 → 9.5 | 73 → 74 / 106 → 102 s | -4 % / +2 % | 70 / 152, 2.0 / 1.8 s, 21 / 23 |
| Warlock | 10 / 25 | 42 → 42 / 82 → 84 (+4 %) | 7.9 → 8.0 / 13.8 → 14.0 | 44 → 43 / 52 → 51 | 0 / +2 % | 40 / 78, 2.1 / 2.0 s, 26 / 27 |
| Shaman | 10 / 25 | 21 → 20 (-7 %) / 42 → 42 | 5.1 → 5.2 / 7.8 → 7.9 | 86 → 83 / 165 → 160 | -6 % / +1 % | 47 / 97, 2.1 / 2.05 s, 25 / 26 |
| Druid | 10 / 25 | 27 → 27 / 55 → 58 (+6 %) | 8.3 → 8.6 / 12.4 → 12.5 | 41 → 39 / 62 → 61 | -4 % / +4 % | 40 / 88, 2.2 / 2.15 s, 23 / 24 |
| Enchantress | 10 / 25 | HPS 35 → 32 / 72 → 66 (-8 %) | 8.5 → 8.1 / 12.5 → 11.7 | 40 → 43 / 61 → 68 | HPS -7 % / -2 % | 40 / 78, 2.0 / 1.9 s, 22 / 23 |
| Sorcerer | 40 / 55 | 204 → 204 / 302 → 310 (+3 %) | 23.2 → 23.4 / 30.7 → 31.4 | 60 → 59 / 68 → 65 | -1 % / +1 % | 184 / 281, 1.7 / 1.6 s, 28 / 30 |
| Overlord | 40 / 55 | 184 → 184 / 257 → 260 (+1 %) | 20.2 → 20.0 / 25.7 → 25.8 | 80 → 81 / 104 → 102 | 0 / +1 % | 345 / 489 per channel, 4.1 / 4.0 s, 12 / 13 |
| The Seer | 40 / 55 | 199 → 200 / 293 → 295 | 20.1 → 19.7 / 23.9 → 23.6 | 80 → 84 / 128 → 133 | +2 % / +2 % | 219 / 300, 1.7 / 1.6 s, 32 / 33 |
| Keeper | 40 / 55 | 104 → 101 / 153 → 155; HPS 129 → 129 / 186 → 188 | 25.4 → 25.3 / 29.4 → 29.5 | 51 → 52 / 75 → 74 | -2 % / +1 % | 169 / 258, 1.9 / 1.8 s, 23 / 24 |
| Prophet | 40 / 55 | HPS 218 → 230 / 322 → 342 (+5 / +6 %) | 22.3 → 23.8 / 22.3 → 24.1 | 65 → 57 / 161 → 124 | HPS -1 % / -2 % | 150 / 191, 1.7 / 1.6 s, 32 / 33 |

"Casts/min" is the filler's rate inside the full rotation. Chained alone, a filler runs 1 / (cast point + cast time)
times a second: 27-37 a minute.

**Zone creep time-to-kill** (the open-world feel; creep HP (20L + 60) x 1.1, the opener only, no auto-attacks)

| Class | Today → after |
|---|---|
| Mage | 4.5 → 6.4 s (L10), 4.3 → 6.1 s (L25) |
| Warlock | 3.3 → 5.1, 3.2 → 5.0 |
| Shaman | 17 → 15 |
| Druid | 13 → 10 |
| Overlord | 6.2 → 9.4-9.7 |
| Sorcerer | 2.1-2.2 s, unchanged (his instant signatures do the opener) |
| Keeper | 11-13 → 6-8 |

The front-loaded volley of the two-nuke classes goes. The vault's 3-6 s target still holds for the Mage and Warlock;
the Overlord's opener is now a channel. This is the price of "small damage"; open question 1.

---

## 4. Risks, engine limits, tests, what the owner feels

### 4.1 Engine and code

- **Minimum cooldown**: the cast system works on a 0.05 s tick. An end-cast within one tick of the deadline counts as
  done. A filler at the cap is 1.0 s, 20 ticks: fine. A cooldown of 0 in object data is **not** used: a second press
  during the hold would be a new order, end the cast as `cancel` and restart it, so a key masher would never land a
  spell. C1 avoids that, because the engine refuses the order while the cooldown runs (P2).
- **Probe F1** (`autotest/tests/engine_facts.lua`, before C1 is built): `BlzStartUnitAbilityCooldown` from inside
  `SPELL_EFFECT` on an `ANcl` hero skill replaces the cooldown the engine just started (shorter and longer). The
  remaining cooldown is read back with `BlzGetUnitAbilityCooldownRemaining`. Fallback if it does not:
  `BlzSetUnitAbilityCooldown(caster, id, level - 1, time)` at `SPELL_CHANNEL` (the P4 route that worked for the
  follow-through). Second fallback: object `acdn` = cast time / 1.5, which accepts that the button lights up early and a
  press then restarts the cast.
- **Queued orders and latency**: `Cast` ends the hold with `stop`, which drops shift-queued orders. Every filler
  therefore needs one key press, about 30 a minute. In a networked game an order reaches the game 0.1-0.25 s after the
  press, so a real player loses 5-12 % of the modelled filler rate. Single-player autotests do not show it. The design
  numbers assume no gap; open question 3 (spell queue).
- **Cast point** (0.3-0.7 s, Druid 0.7) sits outside Casting Speed and is the larger part of the cycle for the Druid
  and Shaman. Scaling it is open question 2. It needs probe F2 (`BlzSetUnitRealField(hero, UNIT_RF_CAST_POINT, ...)`
  takes effect on the next cast) and a `HeroPassives`-style refresh on stat changes.
- **AI and autocast**: no hero is driven by AI. The fillers are `ANcl` copies without autocast. The `Ainf` HoTs had
  their autocast removed (`heroes.md`). The bench bot casts every skill whose cooldown is ready (`autotest/bench`), so it
  spams a filler correctly once C1 is in; check that its priority list puts the signatures before the filler.
- **Mana burn by bosses** (Noaru's `A3K4`, the `nsw3` boss's `A3K7`, cooldown 30): a cast fails only if the caster
  drops below the cost during it (`Cast` reason `mana`). Filler costs are 5-48, so a burn now rarely fails a cast but
  takes a larger share of a continuously drained pool. That is fine, and it is the point of mana burn.
- **Crowd control**: without C3 two fillers (Darkness, Storm Magic) would stun-lock every creep and Thornbind would
  root-lock. C3 is a must-have, not a polish item.
- **Regeneration of Magic (A018)**: its 3-15 % Casting Speed starts to count (+5-10 % Mage DPS at rank 5, already
  inside table 2.4's Mage row at rank 3). Its Brilliance part (0.05-0.25 MP/s self) stays negligible. Arcane Aura
  (Sorcerer, Hab1 0.75 / 1.0 MP/s absolute) is unchanged.
- **Wellspring** without C5 loses 85-95 % of its value. With C5 it can be milked only up to its cap (150 / 200), as
  today.
- **Thermal Shock and attunement**: the filler re-sets Frost every 1.6 s. Elemental Burst therefore spends Frost (1 s
  AoE stun) unless the player fires it right after Flamestrike (Fire, burn). That is a choice, not a lock: Burst keeps
  its 14 s cooldown.
- **Static** sits at 3 almost all the time, so Earthsplitter's x1.6 is the norm. It was already in the "today"
  numbers at x1.5.
- **Shared rows**: A016 (Enchantress / Prophet) and A01I (Warlock / Overlord) are one object each. This design changes
  only A016, with one factor for both (2.5).
- **Save v2**: no ids, slots or skill lists change; the Frost Nova rebase keeps `A2S3`.
- **Workload**: the core change C1-C5 is about 0.5 day plus probes F1 / F2. The nine rows and the object data are
  about 0.5 day (one ops file, `tools/objops/feat-caster-rebalance_w3a.json`). The Frost Nova rebase with A3E6 is
  about 2 h. Tooltips about 2 h. Tests about 0.5 day. Total about 2 days plus one full in-game suite and one bench run.

### 4.2 Tests to add or change

Plain (`python3 tools/test.py`):
- `tests/cast_test.lua`:
  - `Cast.timeFor` caps Casting Speed at 0.50.
  - The filler cooldown equals the effective time and is ended on every interrupt but `removed`.
  - A press during the cast does not reach `Cast.begin` twice (stubbed cooldown).
- `tests/skill_scaling_test.lua`: pin the nine new rows. The test compares the rows with the proposal, so the
  proposal side gets the new rows and a note.
- `tests/cast_t1_test.lua`, `tests/cast_tier2_test.lua`: A01J cast 1.75, A2S3 a cast skill 1.5, `filler = true` on
  the nine.
- `tests/cast_t1_objects_test.py`: new `acdn` / `amcs` pins for A01G, A01J, A00T, A01H, A016. The old-value pins for
  those fields go.
- New `tests/caster_filler_test.py` (object data): every filler has `acdn` equal to its row's `castTime` and
  `Ncl5` 0. A2S3 is `ANcl` with the old icon, button, hotkey and levels. A3E6 is an `AUfn` copy with damage 0.
- New pure test of C3: the lock per caster and target, expiry, two casters on one target.
- `tests/tier2_skills_*_test.lua`: Keeper `THORN_SHARE` 0.4, Seer falloff 0.3, Sorcerer splash 0.7, Wellspring refund
  rule, Siphon step formula.

In game (`autotest/tests/`):
- **Updated**: `cast_t1_data` / `cast_t2_data` (production times), `balance_skill_<code>` for the nine (the formula
  amount follows the rows; the waiting time follows the new cast times), `cast_t2_A2S3_completes` /
  `_interrupt_move` (new, Frost Nova is a cast now), the Prophet Wellspring tests, the Overlord Soul Siphon tick test.
- **New**:
  - `caster_filler_chain`: Ice Magic ordered 5 times back to back on a dummy. Each lands. The cooldown remaining at
    each finish is ≤ 0.05 s. A second order during a cast is refused and the cast still lands. The total time is
    5 x (cast point + 1.5) ± 0.3 s.
  - `caster_filler_casting_speed`: with a `castingSpeed` 0.25 source the cooldown started is 1.2 s. With 0.8 it is
    1.0 s (cap).
  - `caster_filler_interrupt_refund`: a move during a filler cast leaves mana unchanged and the cooldown at 0.
  - `caster_filler_cc_lock`: Magic of Darkness stuns a creep on the first cast and not on the next four within 10 s,
    and stuns again after 10 s. The same for Storm Magic and the Thornbind root.
  - `sorcerer_frost_nova_cast`: A2S3 has a 1.5 s bar. The slow buff of A3E6 is on the target after it lands. The chill
    mark is set, the splash is 0.7 x the base, and Thermal Shock works both ways.
  - `overlord_siphon_casting_speed`: 8 ticks in 4 / 1.25 s with 0.25 Casting Speed; the hero is stopped after the
    last tick.
  - `fact_start_cooldown_override` (F1) and, if open question 2 is taken, `fact_cast_point_field` (F2).
- **Bench**: `prepare --bench --players 3 --only bench_pads`, then `bench_bosses`, both before and after. Pass: per
  caster creep time-to-kill and boss time within ±10 % of the model's prediction, and party boss time within ±10 % of
  the run before.

### 4.3 What the owner should feel on screen

- The cast bar of a Mage, Sorcerer, Seer or healer is almost never empty. The skill button lights up the moment the bar
  turns green, and holding the hotkey rhythm gives a steady stream of small numbers (100-300) instead of two big ones
  every 8 s.
- The mana bar drains in one smooth line. With typical gear it is empty after one to two minutes of non-stop casting.
  A Mana elixir between two casts buys 20-25 s; a regeneration kit makes it last the whole fight.
- Casting Speed shows: a +24 % kit makes the bar visibly shorter (1.5 → 1.2 s) and the boss meter shows about +10 %
  DPS.
- Big hits are still there: Fire Magic, Flamestrike with Thermal Shock, Earthsplitter on 3 Static, Deception of Death,
  Stream of Light, Holy Nova.
- Stuns and roots from the fillers come once per target per 10 s, not on every cast.
- Creeps die a second or two later for the Mage, Warlock and Overlord; bosses die in the same time.

---

## 5. Open questions (owner away; recommended default in bold)

1. **Opener burst**: the Mage, Warlock and Overlord lose 1.5-3.5 s on a zone creep (table 3.4). Accept, or give the
   signature a "first cast on a fresh target +50 %"? **Accept**: it is what "small damage" means, they stay inside
   3-6 s except the Overlord, whose kit is built for long fights.
2. **Cast point and Casting Speed**: scale the hero's cast point by Casting Speed too (`UNIT_RF_CAST_POINT`, probe F2),
   so +x % is closer to +x % filler DPS? **No for v1**. The table numbers assume no; revisit after the play test if the
   stat still feels weak.
3. **Spell queue**: let a filler pressed in the last 0.25 s of its own cast count as "done" and start the next cast,
   to make up for the network delay of a key press? **Not in v1**; measure in the 3-player play test. Add it if casters
   feel sluggish online.
4. **Efficiency tilt**: lower the signature mana costs 15-20 % and raise the filler's, so that when mana is short
   dropping fillers (not the signature) is the right move? Total mana per second stays the same. **No**: fewer changes
   and both numbers stay readable. Revisit if players skip signatures to save mana.
5. **Casting Speed price**: 2 → 5 VP per 1 %, and the cap 50 %? **Cap 50 % now (C2); the price change goes to the next
   item pass.**
6. **Magic of Light factor**: one row for the Enchantress (-8 % HPS) and the Prophet (+6 %). Alternatives: a
   Prophet-only modifier in `prophet.lua`, or trim Holy Nova by 5 %. **Keep one factor**: both are inside ±10 %, and
   over a boss fight both are within -7 % .. -1 %.
7. **Other INT classes**: base heroes (Elfie, Elf), Cursed / Damned, Warcrafter. **Unchanged.** They have no
   cast-time filler and their pacing is not what the request is about. Elfie can get the same treatment later in
   about 1 h (A001 cooldown 1.0, damage x0.45) if the owner wants the caster feel from level 1.
8. **Soul Siphon self-heal**: its share of the Overlord's damage rises, so his self-heal rises by about 25 %. Lower
   `SIPHON_HEAL` 0.40 → 0.32? **Keep 0.40**: it is a self-heal on a fragile caster and does not touch the party's
   numbers.
9. **Mana tightness**: today's per-class time-to-empty ranges from 40 s to 165 s (Shaman, The Seer and Prophet at 55
   rarely run dry). Normalise every class to about 60 s, which costs those three about 5-10 % of their 180 s
   numbers? **No**: keep mana parity per class. The bar now drains visibly anyway; tune per class after the bench.

---

## 6. As built (2026-12-09, branch `feat/caster-rebalance`)

Scope: section 3 (C1-C5, the ten skills of 3.2, the Frost Nova rebase, tooltips of 3.3) and the tests of 4.2. Every open
question of section 5 took its default (orchestrator ruling). The "old" numbers of 3.2 match the live rows and object
data (effective values through `objedit.fields`) for all nine skills; no mismatch.

- **Probe F1 passed** (`systems/libs.md` "Caster rebalance"): `BlzStartUnitAbilityCooldown` inside the `Cast` start
  replaces the engine's cooldown both ways and a second press during the cast is refused without breaking the hold. No
  fallback taken (the first fallback, `BlzSetUnitAbilityCooldown` at `SPELL_CHANNEL`, was probed too and also works).
- **C1** as designed (`Cast.fillerCooldown`, `filler = true` in the rows and in the register options), plus one addition:
  the finish ends the filler's cooldown (`BlzEndUnitAbilityCooldown`), because `Clock.now`'s 1/16 s step can land a cast
  slightly before the restarted cooldown runs out.
- **C2** `Cast.SPEED_CAP` 0.50 through `Cast.cappedSpeed`; the stat panel reads "50.0 % (cap 50 %)" above it
  (`StatPanelRules.CASTING_SPEED_CAP` mirrors the constant; a plain test pins them equal). The old test that cast A001
  at +100 % Casting Speed (`cs_casting_speed`) now checks the capped 0.67 s. **Removed by the owner on 2026-12-10**
  (section 8).
- **C3** is `Cast.takeControl(caster, target)` (mark `filler_cc`, owner the caster, 10 s): used by the A01J / A01H dummy
  stuns (`LOOKS[code].control` in `profession_skills.lua`) and the Thornbind root. Slows (Ice Magic, Frost Nova) are not
  locked.
- **C4** `Overlord.siphonStep(speed)`; the channel is not a `Cast` skill, so the cooldown is restarted at the effect to
  8 x step and ended at the 8th pulse together with the `stop`.
- **C5** `Prophet.spend(spring, cost)`: every spell of the 10 s is refunded from the cap (`spring.left`).
- **Rows and objects** exactly as tabled in 3.2 (ops `tools/objops/feat-caster-rebalance_w3a.json`: `acdn` / `amcs` of
  the nine, the `A3E6` dummy, the A2S3 rebase). Frost Nova's ahdu at level 2 stays unwritten on the Channel copy (unused
  there); `A3E6` keeps the old Frost Nova's 3 s slow, area 250 and stock `Bfro` buff.
- **Tooltips** per 3.3; Soul Siphon says "Cooldown: equal to the channel." and Magic of Light lost "instantly".
- **Bench**: the bot casts every ready skill in list order; a filler is ready again the moment it lands, so
  `autotest/bench/bench.lua` moves the rows with `filler = true` to the end of the list (else no signature would ever
  be cast). The bench itself was not run (section 4.3 says before and after; left to the game lane).
- Not done here: `tools/vault_export.py` and the changelog line (vault work belongs to the main checkout), the bench
  runs, the Casting Speed item price (open question 5).

## 7. Base hero fillers (2026-12-10, branch `feat/base-hero-fillers`)

Owner, 2026-12-10: the caster feel should start at level 1, so open question 7 is taken for both elves. Man and Orc have
no cast-time skill and stay as they are.

| Skill | Was | Now |
|---|---|---|
| A001 Magical strike (Elfie) | (INT + 10 lvl) x (1 + SP), cooldown 8, mana 8 / 9 / 10 / 12 / 15 | filler: (0.45 INT + lvl) x (1 + SP), cooldown = cast (1.0 s), mana 1 / 1 / 1 / 2 / 2 |
| A000 Weak healing (Elfie) | (INT + 10 lvl) x (1 + HP), cooldown 8, mana 8 / 9 / 10 / 12 / 15 | filler with the numbers of A001: (0.45 INT + lvl) x (1 + HP), cooldown = cast (1.0 s), mana 1 / 1 / 1 / 2 / 2 (owner, 2026-12-10, after the first version kept its cooldown) |
| A003 Nature Strike (Elf) | (STR + AGI + INT) x (0.8 + 0.2 lvl) x (1 + SP), cooldown 8, mana 15 / 17 / 19 / 21 / 23 | filler: stats x (0.40 + 0.02 lvl) x (1 + SP), cooldown = cast (1.0 s), mana 3 / 3 / 3 / 4 / 4; the 0.1 s stun and the missile only when `Cast.takeControl` grants the lock |

A01S Mana Strike keeps its 8 s cooldown. Elfie has two fillers, as the Enchantress line has a heal filler and the
other Elfie professions a damage one. Weak healing is not total-neutral: healing non-stop gives 7 / 12 / 18 HPS at
levels 1 / 5 / 9 (was 3 / 6.5 / 10 on cooldown) but every heal now takes the place of a Magical strike, so a solo
Elfie who heals herself for the old 3-10 HPS deals 35-50 % less damage meanwhile than she did.

Model (hand computed, same method as 1.1: one item stat point per level, skill level = ceil(hero level / 2), auto-attacks
at 85 % in the time no cast holds the hero; Elfie attack 5 + 0.5 INT per 2.3 s and no cast point, Elf attack 8 + 0.5 INT
per 1.9 s sped up by AGI and cast point 0.3):

| Hero | Level | Rotation DPS before → after | Per cast before → after | MP/s before → after |
|---|---|---|---|---|
| Elfie | 1 / 5 / 9 | 6.9 → 7.0 / 11.6 → 12.3 / 16.4 → 17.6 | 24 → 7.3 / 52 → 12.9 / 80 → 18.5 | 1.0 → 0.95 / 1.25 → 0.95 / 1.9 → 1.9 |
| Elf (with Mana Strike on cooldown) | 1 / 5 / 9 | 11.4 → 11.3 / 17.6 → 17.7 / 25.4 → 25.5 | 28 → 11.8 / 57 → 18.9 / 97 → 27 | 3.1 → 3.3 / 4.1 → 3.8 / 5.1 → 5.0 |

Half of a base hero's damage used to be auto-attacks, so the per-cast number falls to 23-30 % of the old one (the
profession fillers keep 30-45 %). The Elf's pool (65-110) still empties in 30-50 s of non-stop casting; after that he
is the auto-attacker he was. Not run in game.

## 8. Casting Speed cap removed (2026-12-10, branch `fix/casting-speed-no-cap`)

Owner, 2026-12-10: no cap for now; +100 % turns a 1 s cast into 0.5 s and more speed keeps shortening it, but a cast
never reaches 0 s. The formula stays `time / (1 + Casting Speed)` (`Cast.timeFor`): +100 % halves the time, +200 % takes
a third, +300 % a quarter. `Cast.SPEED_CAP`, `Cast.cappedSpeed` and `StatPanelRules.CASTING_SPEED_CAP` are gone; the stat
panel shows the plain percentage ("80.0 %"). A negative Casting Speed still never lengthens a cast or the Siphon pulse.

- Fillers: the cooldown is still the cast's own time; a 1.5 s filler at +400 % casts in 0.3 s and lands on the first
  `Cast.TICK` past its deadline, the finish ends its cooldown as before (plain test and `caster_filler_casting_speed`).
- Soul Siphon: `Overlord.siphonStep` = 0.5 / (1 + Casting Speed), never below `Overlord.SIPHON_STEP_MIN` 0.05 s (reached
  at +900 %), so an absurd stat cannot make the channel timer spin at 0; at +300 % the 8 pulses come 0.125 s apart
  (`overlord_siphon_high_speed`).
- The item price of the stat (open question 5) matters more now; still for the next item pass.
