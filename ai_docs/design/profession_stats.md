# Profession hero stats: audit and one rule (applied 2026-12-02)

**Superseded 2026-12-09** by `design/hero_stats_rebalance.md` (applied: every class has its own stat line inside one
budget; the template below is history). As built: `systems/heroes.md` "Hero stats".

Owner's request (vault backlog): "Рефакторинг статов (основные + прирост) tier-2 проф, проверить статы tier-1".
**Applied 2026-12-02 (branch `feat/t2-stats`)** with the recommended defaults of section 4 (the owner did not answer): the
full tier-1 template, tier-2 gain 3.0, Wrath on the common template with `PRIMAL_SHARE` 0.25, the Herald / Fallen INT drop
accepted (no `umpm` change: the Herald's 160 mana at 40 covers Ambush + Rallying Verse, the ult is locked until 50). The ops
list below was applied as `tools/objops/feat-t2-stats_w3u.json` (112 ops, re-validated on the map with `ufoo` 0 on the
tier-2 heroes); the A2U4 tooltip says 0.25. As built: `systems/heroes.md` "Hero stats". Sections 1-3 are the audit as
written before the change.

## 0. Facts the numbers rest on

- Gameplay constants (`map/war3mapMisc.txt`): STR = 15 HP and 0.02 HP/s; AGI = 1 % attack speed, **0 armor**; INT = 5
  mana and 0.04 mana/s; primary attribute = 0.5 attack per point (`Stats.PRIMARY_ATTRIBUTE_DAMAGE`). `MaxHeroLevel` 125.
- Stat at level L = base + gain x (L - 1). The swap creates the new hero and `SetHeroLevel`s it, so the tier-2 hero has
  exactly its own formula at the old level; nothing of the old hero's stats carries over.
- Swap levels: tier 1 at `minLevel` 10, tier 2 at `minLevel` 40 (every `TIER2_PROFESSIONS` row). Tier-2 skill levels
  are planned at hero 40 / 45 / 50 / 55 / 60 (Book IV at 60), so the tables use **40 (swap)** and **60 (end of
  tier-2 content)**. A player may swap later than 40; that only widens the gaps below.
- Tier-2 skill budget (`design/tier2_skills.md` section 2) assumes the **primary stat ≈ 120 at level 40** with gear
  at 50 % of the VP budget. Today a tier-2 caster has 50 INT naked at 40, so gear has to carry 70 of the 120.
- Skills scale with: INT (all casters, healers, Paladin heals), STR (Knight, Rider, Fallen heal, Paladin damage, Defender
  Retribution, Steel Armor / Druid block / Call of Courage), AGI (Archer, Herald, Sniper), `S` = max(STR, AGI) (Wrath),
  ATK and ARMOR (Fallen, Defender).
- Stock defaults where a field is absent (World Editor prunes values equal to the base): `Hpal` STR 22 +2.7, AGI 13 +1.5,
  INT 17 +1.8, primary STR; `Hblm` STR 18 +2.0, AGI 14 +1.0, INT 19 +3.0, primary INT. `Hjai` (Damned's base) could not
  be read offline; every stock hero grows about 5.5-6.5 per level in total.

## 1. Current table

Columns: base at level 1 and gains are STR / AGI / INT; totals at 40 and 60 are STR / AGI / INT (sum), no items. For
tier 2, "vs parent@40" is tier-2 minus parent at level 40, the stat change the player sees at the swap.

| Hero | Tier | Parent | Role | Primary | Base S / A / I | Gain S / A / I = total | At 40 | At 60 | Issues |
|---|---|---|---|---|---|---|---|---|---|
| `H00B` Berserk | 1 | `H004` | melee DPS | STR | 22 / 18 / 5 | 1 / 0.5 / 0.75 = 2.25 | 61 / 37.5 / 34.25 (132.75) | 81 / 47.5 / 49.25 (177.75) | `ustr` absent = stock Hpal 22; AGI base 18 but AGI gain 0.5 < INT 0.75 (melee DPS growing INT) |
| `H00F` Shaman | 1 | `H004` | caster | INT | 18 / 5 / 22 | 0.75 / 0.5 / 1 = 2.25 | 47.25 / 24.5 / 61 (132.75) | 62.25 / 34.5 / 81 (177.75) | `ustr` absent = stock Hblm 18 (highest STR of all casters); AGI 5 |
| `H00J` Warlock | 1 | `H001` | caster | INT | 14 / 9 / 21 | 0.75 / 0.5 / 1 = 2.25 | 43.25 / 28.5 / 60 (131.75) | 58.25 / 38.5 / 80 (176.75) | ok (template 21 / 14 / 9) |
| `H00A` Knight | 1 | `H001` | tank | STR | 21 / 9 / 14 | 1 / 0.5 / 0.75 = 2.25 | 60 / 28.5 / 43.25 (131.75) | 80 / 38.5 / 58.25 (176.75) | ok (template) |
| `H00D` Soul Warden | 1 | `H002` | melee bruiser | STR | 21 / 14 / 9 | 1 / 0.75 / 0.5 = 2.25 | 60 / 43.25 / 28.5 (131.75) | 80 / 58.25 / 38.5 (176.75) | ok (template) |
| `H00G` Druid | 1 | `H002` | caster/healer | INT | 11 / 12 / 21 | 0.75 / 0.5 / 1 = 2.25 | 40.25 / 31.5 / 60 (131.75) | 55.25 / 41.5 / 80 (176.75) | STR 11 / AGI 12: secondary base AGI but secondary gain STR |
| `H00H` Mage | 1 | `H002` | caster | INT | 9 / 14 / 21 | 0.75 / 0.5 / 1 = 2.25 | 38.25 / 33.5 / 60 (131.75) | 53.25 / 43.5 / 80 (176.75) | `uagi` absent = stock Hblm 14: secondary base AGI but secondary gain STR |
| `H00E` Enchantress | 1 | `H00K` | healer | INT | 13 / 9 / 20 | 0.75 / 0.5 / 1 = 2.25 | 42.25 / 28.5 / 59 (129.75) | 57.25 / 38.5 / 79 (174.75) | base sum 42 (2 under the others) |
| `H00I` Archer | 1 | `H00K` | ranged DPS | AGI | 9 / 20 / 13 | 0.75 / 0.5 / 1 = 2.25 | 38.25 / 39.5 / 52 (129.75) | 53.25 / 49.5 / 72 (174.75) | **primary AGI grows 0.5, INT 1.0**: AGI falls behind INT at level 15; skills scale AGI |
| `H00L` Cursed | 1 | `H00K` | caster | INT | 9 / 11 / 22 | 0.75 / 0.5 / 1 = 2.25 | 38.25 / 30.5 / 61 (129.75) | 53.25 / 40.5 / 81 (174.75) | STR 9 / AGI 11: secondary base AGI but secondary gain STR |
| `H00C` Bard | 1 | `H00K` | melee support | INT | 13 / 9 / 20 | 1 / 0.5 / 0.75 = 2.25 | 52 / 28.5 / 49.25 (129.75) | 72 / 38.5 / 64.25 (174.75) | primary INT grows 0.75, STR 1.0 (primary < secondary) |
| `H00N` Rider | 2 | `H00B` | melee DPS AoE | STR | 12 / 5 / 8 | 1 / 0.5 / 0.75 = 2.25 | 51 / 24.5 / 37.25 (112.75) | 71 / 34.5 / 52.25 (157.75) | vs parent@40 -10.00/-13.00/+3.00 sum -20.0; **copy of base Man**: sum -20 vs Berserk at 40 (STR -10 = -150 HP) |
| `H00M` Defender | 2 | `H00A` | tank | STR | 28 / 12 / 10 | 1 / 0.75 / 0.5 = 2.25 | 67 / 41.25 / 29.5 (137.75) | 87 / 56.25 / 39.5 (182.75) | vs parent@40 +7.00/+12.75/-13.75 sum +6.0; INT -13.75 at swap (-69 mana); +6 sum only |
| `H000` Fallen | 2 | `H00A` | melee bruiser | STR | 23 / 14 / 8 | 1 / 0.75 / 0.25 = 2 | 62 / 43.25 / 17.75 (123) | 82 / 58.25 / 22.75 (163) | vs parent@40 +2.00/+14.75/-25.50 sum -8.8; gain total 2.0 (only hero under 2.25); INT -25.5 at swap (-128 mana) |
| `H00P` Paladin | 2 | `H00A` | battle healer | STR | 24 / 10 / 16 | 0.9 / 0.5 / 0.85 = 2.25 | 59.1 / 29.5 / 49.15 (137.75) | 77.1 / 39.5 / 66.15 (182.75) | vs parent@40 -0.90/+1.00/+5.90 sum +6.0; STR -0.9 at swap; +6 sum only |
| `H003` Overlord | 2 | `H00J` | caster DoT | INT | 7 / 5 / 11 | 0.75 / 0.5 / 1 = 2.25 | 36.25 / 24.5 / 50 (110.75) | 51.25 / 34.5 / 70 (155.75) | vs parent@40 -7.00/-4.00/-10.00 sum -21.0; **copy of base Elfie** 7 / 5 / 11: every stat drops at swap, sum -21 |
| `H2W0` Warcrafter | 2 | `H00F` | support buffs | INT | 7 / 5 / 11 | 0.75 / 0.5 / 1 = 2.25 | 36.25 / 24.5 / 50 (110.75) | 51.25 / 34.5 / 70 (155.75) | vs parent@40 -11.00/+0.00/-11.00 sum -22.0; **Elfie copy**: STR -11 (-165 HP), INT -11 at swap |
| `H00S` The Seer | 2 | `H00F` | caster control | INT | 7 / 5 / 11 | 0.75 / 0.5 / 1 = 2.25 | 36.25 / 24.5 / 50 (110.75) | 51.25 / 34.5 / 70 (155.75) | vs parent@40 -11.00/+0.00/-11.00 sum -22.0; **Elfie copy**: STR -11 (-165 HP), INT -11 at swap |
| `H00X` Wrath | 2 | `H00D` | off-tank / DD | INT | 12 / 6 / 10 | 0.5 / 0.25 / 0.4 = 1.15 | 31.5 / 15.75 / 25.6 (72.85) | 41.5 / 20.75 / 33.6 (95.85) | vs parent@40 -28.50/-27.50/-2.90 sum -58.9; **gain total 1.15**, sum -59 at swap (on purpose, Primal Balance); skills scale S = max(STR, AGI) = 31.5 vs 60 on the Soul Warden; `uhpm` 301 patch |
| `H00T` Keeper | 2 | `H00G` | healer HoT | INT | 7 / 5 / 11 | 0.75 / 0.5 / 1 = 2.25 | 36.25 / 24.5 / 50 (110.75) | 51.25 / 34.5 / 70 (155.75) | vs parent@40 -4.00/-7.00/-10.00 sum -21.0; **Elfie copy**: sum -21 at swap |
| `H00U` Sorcerer | 2 | `H00H` | caster burst | INT | 7 / 5 / 11 | 0.75 / 0.5 / 1 = 2.25 | 36.25 / 24.5 / 50 (110.75) | 51.25 / 34.5 / 70 (155.75) | vs parent@40 -2.00/-9.00/-10.00 sum -21.0; **Elfie copy**: sum -21 at swap |
| `H00V` Prophet | 2 | `H00E` | healer | INT | 7 / 5 / 11 | 0.75 / 0.5 / 1 = 2.25 | 36.25 / 24.5 / 50 (110.75) | 51.25 / 34.5 / 70 (155.75) | vs parent@40 -6.00/-4.00/-9.00 sum -19.0; **Elfie copy**: sum -19 at swap |
| `H00W` Sniper | 2 | `H00I` | ranged DPS | AGI | 9 / 20 / 13 | 0.75 / 1 / 0.5 = 2.25 | 38.25 / 59 / 32.5 (129.75) | 53.25 / 79 / 42.5 (174.75) | vs parent@40 +0.00/+19.50/-19.50 sum +0.0; `uagp` absent = stock Hblm 1.0; sum +0 at swap (AGI +19.5 bought by INT -19.5) |
| `H02L` Damned | 2 | `H00L` | support debuffs | stock (INT) | stock Hjai, nothing set | stock Hjai | — | — | **stock Jaina copy: no stat field set**; stock heroes grow about 6 per level (2.7x the map's 2.25), so the Damned outgrows everyone; `uhpm` stock too (others 1) |
| `H00Q` Herald | 2 | `H00C` | melee DPS ST | AGI | 13 / 20 / 9 | 1 / 0.75 / 0.5 = 2.25 | 52 / 49.25 / 28.5 (129.75) | 72 / 64.25 / 38.5 (174.75) | vs parent@40 +0.00/+20.75/-20.75 sum +0.0; primary AGI grows 0.75 < STR 1.0; sum +0 at swap |

Base heroes (for the tier-1 check): Orc `H004` 13 / 9 / 3 (+1 / 1 / 0.25), Man `H001` 12 / 5 / 8 (+1 / 0.5 / 0.75),
Elf `H002` 10 / 10 / 10 (+0.75 each), Elfie `H00K` 7 / 5 / 11 (+0.75 / 0.5 / 1). All total 2.25 per level.

### Findings

1. **Seven tier-2 heroes are placeholder copies of a base hero** (Rider = Man; Overlord, Warcrafter, The Seer, Keeper,
   Sorcerer, Prophet = Elfie 7 / 5 / 11): the swap at 40 *lowers* every stat, by 19-22 points in total (The Seer and
   Warcrafter lose 165 HP and 55 mana; the Rider loses 150 HP).
2. **Damned `H02L` has no stat fields at all**: a stock Jaina copy, growing about 2.7x faster than every other hero.
3. **Tier 2 grows no faster than tier 1** (2.25 per level everywhere, Fallen 2.0, Wrath 1.15), so tier 2 is a reskin
   statwise: at 60 a tier-2 hero has the same totals as its parent would have had.
4. **Wrath `H00X` grows 1.15 per level** to keep its level-40 attack equal under Primal Balance (0.5 attack per stat
   point). Side effects: its skills scale with S = 31.5 at 40 (Soul Warden 60, budget 120), and the fixed `uhpm` 301 HP
   patch falls behind with level (at 60: 924 HP vs 1201 for the Soul Warden it replaced).
5. **Tier 1 is close to one template (21 / 14 / 9, gains 1 / 0.75 / 0.5) with drift**: Archer's primary AGI grows 0.5
   while INT grows 1.0 (AGI is passed by INT at level 15; all Archer skills scale AGI, and the Archer was already
   measured too weak at 42); Bard and Herald grow their primary slower than STR; Berserk grows INT over AGI; Mage, Druid,
   Cursed have AGI as the second-highest base but STR as the second-highest gain; Shaman's STR 18 is a stock value
   left in place. Totals are equal (2.25), so these are shape fixes, not power fixes.

## 2. The rule

- **Shape by role**: each hero ranks its stats primary > secondary > tertiary. STR heroes (tank, melee, bruiser):
  STR > AGI > INT, except tanks STR > INT > AGI (mana for a long fight, AGI gives no armor here). AGI heroes (Archer,
  Sniper, Herald): AGI > STR > INT. INT heroes (casters, healers, supports, Bard): INT > STR > AGI (STR is their HP).
- **Tier 1**: base 21 / 14 / 9, gains **1.0 / 0.75 / 0.5** (total 2.25, as now).
- **Tier 2**: base 21 / 14 / 9, gains **1.5 / 0.9 / 0.6** (total 3.0). Hybrid exception: Paladin STR 1.2 / INT 1.2 /
  AGI 0.6 (heals scale INT, hits scale STR).
- **No drop on the swap**: with the same base and every gain ≥ the parent's, each stat at the swap is ≥ the parent's,
  except a stat the new role demotes (Fallen INT -10.85, Herald INT -27.6; both by design).

Reasoning: one template makes every hero's numbers predictable and the tooltip honest (primary always grows fastest).
Equal bases mean the swap is a jump only in slope: at 40 the tier-2 hero gets primary +19.5 and total +29 (about +10
attack and +40-50 % more primary for skill scaling), and the gap keeps growing to +44 primary at 60, which is what a
tier should feel like. Naked primary at 40 becomes 79.5, so gear at 50 % VP lands near the 120 the tier-2 skill numbers
were tuned for, instead of 50 + 70. Totals stay equal inside a tier, so balance between professions stays in the skills.

## 3. Proposed table

At 40 / at 60 = STR / AGI / INT (sum). Last column: tier 1 = change against its base hero at level 10 (the tier-1 swap);
tier 2 = change against the proposed parent at level 40.

| Hero | Primary | Base S / A / I | Gain S / A / I | At 40 | At 60 | Swap check |
|---|---|---|---|---|---|---|
| `H00B` Berserk | STR | 21 / 14 / 9 | 1 / 0.75 / 0.5 | 60 / 43.25 / 28.5 (131.75) | 80 / 58.25 / 38.5 (176.75) | @10 vs base +8.00/+2.75/+8.25 |
| `H00F` Shaman | INT | 14 / 9 / 21 | 0.75 / 0.5 / 1 | 43.25 / 28.5 / 60 (131.75) | 58.25 / 38.5 / 80 (176.75) | @10 vs base -1.25/-4.50/+24.75 |
| `H00J` Warlock | INT | 14 / 9 / 21 | 0.75 / 0.5 / 1 | 43.25 / 28.5 / 60 (131.75) | 58.25 / 38.5 / 80 (176.75) | @10 vs base -0.25/+4.00/+15.25 |
| `H00A` Knight | STR | 21 / 9 / 14 | 1 / 0.5 / 0.75 | 60 / 28.5 / 43.25 (131.75) | 80 / 38.5 / 58.25 (176.75) | @10 vs base +9.00/+4.00/+6.00 |
| `H00D` Soul Warden | STR | 21 / 14 / 9 | 1 / 0.75 / 0.5 | 60 / 43.25 / 28.5 (131.75) | 80 / 58.25 / 38.5 (176.75) | @10 vs base +13.25/+4.00/-3.25 |
| `H00G` Druid | INT | 14 / 9 / 21 | 0.75 / 0.5 / 1 | 43.25 / 28.5 / 60 (131.75) | 58.25 / 38.5 / 80 (176.75) | @10 vs base +4.00/-3.25/+13.25 |
| `H00H` Mage | INT | 14 / 9 / 21 | 0.75 / 0.5 / 1 | 43.25 / 28.5 / 60 (131.75) | 58.25 / 38.5 / 80 (176.75) | @10 vs base +4.00/-3.25/+13.25 |
| `H00E` Enchantress | INT | 14 / 9 / 21 | 0.75 / 0.5 / 1 | 43.25 / 28.5 / 60 (131.75) | 58.25 / 38.5 / 80 (176.75) | @10 vs base +7.00/+4.00/+10.00 |
| `H00I` Archer | AGI | 14 / 21 / 9 | 0.75 / 1 / 0.5 | 43.25 / 60 / 28.5 (131.75) | 58.25 / 80 / 38.5 (176.75) | @10 vs base +7.00/+20.50/-6.50 |
| `H00L` Cursed | INT | 14 / 9 / 21 | 0.75 / 0.5 / 1 | 43.25 / 28.5 / 60 (131.75) | 58.25 / 38.5 / 80 (176.75) | @10 vs base +7.00/+4.00/+10.00 |
| `H00C` Bard | INT | 14 / 9 / 21 | 0.75 / 0.5 / 1 | 43.25 / 28.5 / 60 (131.75) | 58.25 / 38.5 / 80 (176.75) | @10 vs base +7.00/+4.00/+10.00 |
| `H00N` Rider | STR | 21 / 14 / 9 | 1.5 / 0.9 / 0.6 | 79.5 / 49.1 / 32.4 (161) | 109.5 / 67.1 / 44.4 (221) | +19.50/+5.85/+3.90 |
| `H00M` Defender | STR | 21 / 9 / 14 | 1.5 / 0.6 / 0.9 | 79.5 / 32.4 / 49.1 (161) | 109.5 / 44.4 / 67.1 (221) | +19.50/+3.90/+5.85 |
| `H000` Fallen | STR | 21 / 14 / 9 | 1.5 / 0.9 / 0.6 | 79.5 / 49.1 / 32.4 (161) | 109.5 / 67.1 / 44.4 (221) | +19.50/+20.60/-10.85 |
| `H00P` Paladin | STR | 21 / 9 / 14 | 1.2 / 0.6 / 1.2 | 67.8 / 32.4 / 60.8 (161) | 91.8 / 44.4 / 84.8 (221) | +7.80/+3.90/+17.55 |
| `H003` Overlord | INT | 14 / 9 / 21 | 0.9 / 0.6 / 1.5 | 49.1 / 32.4 / 79.5 (161) | 67.1 / 44.4 / 109.5 (221) | +5.85/+3.90/+19.50 |
| `H2W0` Warcrafter | INT | 14 / 9 / 21 | 0.9 / 0.6 / 1.5 | 49.1 / 32.4 / 79.5 (161) | 67.1 / 44.4 / 109.5 (221) | +5.85/+3.90/+19.50 |
| `H00S` The Seer | INT | 14 / 9 / 21 | 0.9 / 0.6 / 1.5 | 49.1 / 32.4 / 79.5 (161) | 67.1 / 44.4 / 109.5 (221) | +5.85/+3.90/+19.50 |
| `H00X` Wrath | STR | 21 / 14 / 9 | 1.5 / 0.9 / 0.6 | 79.5 / 49.1 / 32.4 (161) | 109.5 / 67.1 / 44.4 (221) | +19.50/+5.85/+3.90 |
| `H00T` Keeper | INT | 14 / 9 / 21 | 0.9 / 0.6 / 1.5 | 49.1 / 32.4 / 79.5 (161) | 67.1 / 44.4 / 109.5 (221) | +5.85/+3.90/+19.50 |
| `H00U` Sorcerer | INT | 14 / 9 / 21 | 0.9 / 0.6 / 1.5 | 49.1 / 32.4 / 79.5 (161) | 67.1 / 44.4 / 109.5 (221) | +5.85/+3.90/+19.50 |
| `H00V` Prophet | INT | 14 / 9 / 21 | 0.9 / 0.6 / 1.5 | 49.1 / 32.4 / 79.5 (161) | 67.1 / 44.4 / 109.5 (221) | +5.85/+3.90/+19.50 |
| `H00W` Sniper | AGI | 14 / 21 / 9 | 0.9 / 1.5 / 0.6 | 49.1 / 79.5 / 32.4 (161) | 67.1 / 109.5 / 44.4 (221) | +5.85/+19.50/+3.90 |
| `H02L` Damned | INT | 14 / 9 / 21 | 0.9 / 0.6 / 1.5 | 49.1 / 32.4 / 79.5 (161) | 67.1 / 44.4 / 109.5 (221) | +5.85/+3.90/+19.50 |
| `H00Q` Herald | AGI | 14 / 21 / 9 | 0.9 / 1.5 / 0.6 | 49.1 / 79.5 / 32.4 (161) | 67.1 / 109.5 / 44.4 (221) | +5.85/+51.00/-27.60 |

Notes on the proposed table:
- Tier-1 swap at 10 still drops a tertiary stat by up to 6.5 (Archer INT, Shaman AGI -4.5, Druid / Mage AGI -3.25, Soul
  Warden INT -3.25): small, and the primary always jumps +10..+25.
- Tier-1 HP change at 40 (STR x 15): Shaman -60, Bard -131 (its STR gain goes 1.0 → 0.75), Berserk -15; Mage, Cursed,
  Archer +75, Druid +45, Enchantress +15. Mana at 40 (INT x 5): Archer -118, Berserk -29.
- **Wrath needs one code change with the stats**: `SoulWarden.PRIMAL_SHARE` 0.50 → 0.25
  (`src/heroes/spells/soul_warden.lua`). Attack from Primal Balance: 40 at level 40 (today 36), 55 at 60 (today 48).
  `uhpm` 301 → 1 (HP at 40 = 1 + 79.5 x 15 = 1193, today 766: the autotest `tier2_rev2_melee` pins 766 and must move).
  `upra` → STR (the delta code subtracts whatever the engine's primary bonus is, so it is primary-agnostic). Mode stays
  Bear by default (STR 79.5 vs AGI 49); Wolf now needs +31 AGI from items instead of +16.
- Damned `uhpm` → 1 like every other profession hero (stock `Hjai` keeps its own base HP).

### Ops (`tools/objops/feat-t2-stats_w3u.json`)

Old → new per hero (the "Current" and "Proposed" tables give both values; absent = stock default). Checked with
`python3 -I tools/objedit.py apply` (preview) on a copy of `map/war3map.w3u` + `war3mapSkin.w3u`: all 112 ops apply.
Fields: `ustr`/`uagi`/`uint` int, `ustp`/`uagp`/`uinp` unreal, `upra` string, `uhpm` int. Values equal to the base's
stock default (Wrath `upra` STR on `Hpal`, Damned `upra` INT on `Hjai`) will be pruned by the next World Editor save;
harmless.

```json
[
  {"op": "set", "obj": "H00B", "field": "ustr", "level": 0, "type": "int", "value": 21},
  {"op": "set", "obj": "H00B", "field": "uagi", "level": 0, "type": "int", "value": 14},
  {"op": "set", "obj": "H00B", "field": "uagp", "level": 0, "type": "unreal", "value": 0.75},
  {"op": "set", "obj": "H00B", "field": "uint", "level": 0, "type": "int", "value": 9},
  {"op": "set", "obj": "H00B", "field": "uinp", "level": 0, "type": "unreal", "value": 0.5},
  {"op": "set", "obj": "H00F", "field": "ustr", "level": 0, "type": "int", "value": 14},
  {"op": "set", "obj": "H00F", "field": "uagi", "level": 0, "type": "int", "value": 9},
  {"op": "set", "obj": "H00F", "field": "uint", "level": 0, "type": "int", "value": 21},
  {"op": "set", "obj": "H00G", "field": "ustr", "level": 0, "type": "int", "value": 14},
  {"op": "set", "obj": "H00G", "field": "uagi", "level": 0, "type": "int", "value": 9},
  {"op": "set", "obj": "H00H", "field": "ustr", "level": 0, "type": "int", "value": 14},
  {"op": "set", "obj": "H00H", "field": "uagi", "level": 0, "type": "int", "value": 9},
  {"op": "set", "obj": "H00E", "field": "ustr", "level": 0, "type": "int", "value": 14},
  {"op": "set", "obj": "H00E", "field": "uint", "level": 0, "type": "int", "value": 21},
  {"op": "set", "obj": "H00I", "field": "ustr", "level": 0, "type": "int", "value": 14},
  {"op": "set", "obj": "H00I", "field": "uagi", "level": 0, "type": "int", "value": 21},
  {"op": "set", "obj": "H00I", "field": "uagp", "level": 0, "type": "unreal", "value": 1.0},
  {"op": "set", "obj": "H00I", "field": "uint", "level": 0, "type": "int", "value": 9},
  {"op": "set", "obj": "H00I", "field": "uinp", "level": 0, "type": "unreal", "value": 0.5},
  {"op": "set", "obj": "H00L", "field": "ustr", "level": 0, "type": "int", "value": 14},
  {"op": "set", "obj": "H00L", "field": "uagi", "level": 0, "type": "int", "value": 9},
  {"op": "set", "obj": "H00L", "field": "uint", "level": 0, "type": "int", "value": 21},
  {"op": "set", "obj": "H00C", "field": "ustr", "level": 0, "type": "int", "value": 14},
  {"op": "set", "obj": "H00C", "field": "ustp", "level": 0, "type": "unreal", "value": 0.75},
  {"op": "set", "obj": "H00C", "field": "uint", "level": 0, "type": "int", "value": 21},
  {"op": "set", "obj": "H00C", "field": "uinp", "level": 0, "type": "unreal", "value": 1.0},
  {"op": "set", "obj": "H00N", "field": "ustr", "level": 0, "type": "int", "value": 21},
  {"op": "set", "obj": "H00N", "field": "ustp", "level": 0, "type": "unreal", "value": 1.5},
  {"op": "set", "obj": "H00N", "field": "uagi", "level": 0, "type": "int", "value": 14},
  {"op": "set", "obj": "H00N", "field": "uagp", "level": 0, "type": "unreal", "value": 0.9},
  {"op": "set", "obj": "H00N", "field": "uint", "level": 0, "type": "int", "value": 9},
  {"op": "set", "obj": "H00N", "field": "uinp", "level": 0, "type": "unreal", "value": 0.6},
  {"op": "set", "obj": "H00M", "field": "ustr", "level": 0, "type": "int", "value": 21},
  {"op": "set", "obj": "H00M", "field": "ustp", "level": 0, "type": "unreal", "value": 1.5},
  {"op": "set", "obj": "H00M", "field": "uagi", "level": 0, "type": "int", "value": 9},
  {"op": "set", "obj": "H00M", "field": "uagp", "level": 0, "type": "unreal", "value": 0.6},
  {"op": "set", "obj": "H00M", "field": "uint", "level": 0, "type": "int", "value": 14},
  {"op": "set", "obj": "H00M", "field": "uinp", "level": 0, "type": "unreal", "value": 0.9},
  {"op": "set", "obj": "H000", "field": "ustr", "level": 0, "type": "int", "value": 21},
  {"op": "set", "obj": "H000", "field": "ustp", "level": 0, "type": "unreal", "value": 1.5},
  {"op": "set", "obj": "H000", "field": "uagp", "level": 0, "type": "unreal", "value": 0.9},
  {"op": "set", "obj": "H000", "field": "uint", "level": 0, "type": "int", "value": 9},
  {"op": "set", "obj": "H000", "field": "uinp", "level": 0, "type": "unreal", "value": 0.6},
  {"op": "set", "obj": "H00P", "field": "ustr", "level": 0, "type": "int", "value": 21},
  {"op": "set", "obj": "H00P", "field": "ustp", "level": 0, "type": "unreal", "value": 1.2},
  {"op": "set", "obj": "H00P", "field": "uagi", "level": 0, "type": "int", "value": 9},
  {"op": "set", "obj": "H00P", "field": "uagp", "level": 0, "type": "unreal", "value": 0.6},
  {"op": "set", "obj": "H00P", "field": "uint", "level": 0, "type": "int", "value": 14},
  {"op": "set", "obj": "H00P", "field": "uinp", "level": 0, "type": "unreal", "value": 1.2},
  {"op": "set", "obj": "H003", "field": "ustr", "level": 0, "type": "int", "value": 14},
  {"op": "set", "obj": "H003", "field": "ustp", "level": 0, "type": "unreal", "value": 0.9},
  {"op": "set", "obj": "H003", "field": "uagi", "level": 0, "type": "int", "value": 9},
  {"op": "set", "obj": "H003", "field": "uagp", "level": 0, "type": "unreal", "value": 0.6},
  {"op": "set", "obj": "H003", "field": "uint", "level": 0, "type": "int", "value": 21},
  {"op": "set", "obj": "H003", "field": "uinp", "level": 0, "type": "unreal", "value": 1.5},
  {"op": "set", "obj": "H2W0", "field": "ustr", "level": 0, "type": "int", "value": 14},
  {"op": "set", "obj": "H2W0", "field": "ustp", "level": 0, "type": "unreal", "value": 0.9},
  {"op": "set", "obj": "H2W0", "field": "uagi", "level": 0, "type": "int", "value": 9},
  {"op": "set", "obj": "H2W0", "field": "uagp", "level": 0, "type": "unreal", "value": 0.6},
  {"op": "set", "obj": "H2W0", "field": "uint", "level": 0, "type": "int", "value": 21},
  {"op": "set", "obj": "H2W0", "field": "uinp", "level": 0, "type": "unreal", "value": 1.5},
  {"op": "set", "obj": "H00S", "field": "ustr", "level": 0, "type": "int", "value": 14},
  {"op": "set", "obj": "H00S", "field": "ustp", "level": 0, "type": "unreal", "value": 0.9},
  {"op": "set", "obj": "H00S", "field": "uagi", "level": 0, "type": "int", "value": 9},
  {"op": "set", "obj": "H00S", "field": "uagp", "level": 0, "type": "unreal", "value": 0.6},
  {"op": "set", "obj": "H00S", "field": "uint", "level": 0, "type": "int", "value": 21},
  {"op": "set", "obj": "H00S", "field": "uinp", "level": 0, "type": "unreal", "value": 1.5},
  {"op": "set", "obj": "H00X", "field": "ustr", "level": 0, "type": "int", "value": 21},
  {"op": "set", "obj": "H00X", "field": "ustp", "level": 0, "type": "unreal", "value": 1.5},
  {"op": "set", "obj": "H00X", "field": "uagi", "level": 0, "type": "int", "value": 14},
  {"op": "set", "obj": "H00X", "field": "uagp", "level": 0, "type": "unreal", "value": 0.9},
  {"op": "set", "obj": "H00X", "field": "uint", "level": 0, "type": "int", "value": 9},
  {"op": "set", "obj": "H00X", "field": "uinp", "level": 0, "type": "unreal", "value": 0.6},
  {"op": "set", "obj": "H00X", "field": "upra", "level": 0, "type": "string", "value": "STR"},
  {"op": "set", "obj": "H00T", "field": "ustr", "level": 0, "type": "int", "value": 14},
  {"op": "set", "obj": "H00T", "field": "ustp", "level": 0, "type": "unreal", "value": 0.9},
  {"op": "set", "obj": "H00T", "field": "uagi", "level": 0, "type": "int", "value": 9},
  {"op": "set", "obj": "H00T", "field": "uagp", "level": 0, "type": "unreal", "value": 0.6},
  {"op": "set", "obj": "H00T", "field": "uint", "level": 0, "type": "int", "value": 21},
  {"op": "set", "obj": "H00T", "field": "uinp", "level": 0, "type": "unreal", "value": 1.5},
  {"op": "set", "obj": "H00U", "field": "ustr", "level": 0, "type": "int", "value": 14},
  {"op": "set", "obj": "H00U", "field": "ustp", "level": 0, "type": "unreal", "value": 0.9},
  {"op": "set", "obj": "H00U", "field": "uagi", "level": 0, "type": "int", "value": 9},
  {"op": "set", "obj": "H00U", "field": "uagp", "level": 0, "type": "unreal", "value": 0.6},
  {"op": "set", "obj": "H00U", "field": "uint", "level": 0, "type": "int", "value": 21},
  {"op": "set", "obj": "H00U", "field": "uinp", "level": 0, "type": "unreal", "value": 1.5},
  {"op": "set", "obj": "H00V", "field": "ustr", "level": 0, "type": "int", "value": 14},
  {"op": "set", "obj": "H00V", "field": "ustp", "level": 0, "type": "unreal", "value": 0.9},
  {"op": "set", "obj": "H00V", "field": "uagi", "level": 0, "type": "int", "value": 9},
  {"op": "set", "obj": "H00V", "field": "uagp", "level": 0, "type": "unreal", "value": 0.6},
  {"op": "set", "obj": "H00V", "field": "uint", "level": 0, "type": "int", "value": 21},
  {"op": "set", "obj": "H00V", "field": "uinp", "level": 0, "type": "unreal", "value": 1.5},
  {"op": "set", "obj": "H00W", "field": "ustr", "level": 0, "type": "int", "value": 14},
  {"op": "set", "obj": "H00W", "field": "ustp", "level": 0, "type": "unreal", "value": 0.9},
  {"op": "set", "obj": "H00W", "field": "uagi", "level": 0, "type": "int", "value": 21},
  {"op": "set", "obj": "H00W", "field": "uagp", "level": 0, "type": "unreal", "value": 1.5},
  {"op": "set", "obj": "H00W", "field": "uint", "level": 0, "type": "int", "value": 9},
  {"op": "set", "obj": "H00W", "field": "uinp", "level": 0, "type": "unreal", "value": 0.6},
  {"op": "set", "obj": "H02L", "field": "ustr", "level": 0, "type": "int", "value": 14},
  {"op": "set", "obj": "H02L", "field": "ustp", "level": 0, "type": "unreal", "value": 0.9},
  {"op": "set", "obj": "H02L", "field": "uagi", "level": 0, "type": "int", "value": 9},
  {"op": "set", "obj": "H02L", "field": "uagp", "level": 0, "type": "unreal", "value": 0.6},
  {"op": "set", "obj": "H02L", "field": "uint", "level": 0, "type": "int", "value": 21},
  {"op": "set", "obj": "H02L", "field": "uinp", "level": 0, "type": "unreal", "value": 1.5},
  {"op": "set", "obj": "H02L", "field": "upra", "level": 0, "type": "string", "value": "INT"},
  {"op": "set", "obj": "H00Q", "field": "ustr", "level": 0, "type": "int", "value": 14},
  {"op": "set", "obj": "H00Q", "field": "ustp", "level": 0, "type": "unreal", "value": 0.9},
  {"op": "set", "obj": "H00Q", "field": "uagi", "level": 0, "type": "int", "value": 21},
  {"op": "set", "obj": "H00Q", "field": "uagp", "level": 0, "type": "unreal", "value": 1.5},
  {"op": "set", "obj": "H00Q", "field": "uinp", "level": 0, "type": "unreal", "value": 0.6},
  {"op": "set", "obj": "H00X", "field": "uhpm", "level": 0, "type": "int", "value": 1},
  {"op": "set", "obj": "H02L", "field": "uhpm", "level": 0, "type": "int", "value": 1}
]
```

Ops per hero (field old → new):
- Tier 1: Berserk `ustr` 22 → 21, `uagi` 18 → 14, `uagp` 0.5 → 0.75, `uint` 5 → 9, `uinp` 0.75 → 0.5 · Shaman `ustr`
  18 → 14, `uagi` 5 → 9, `uint` 22 → 21 · Druid `ustr` 11 → 14, `uagi` 12 → 9 · Mage `ustr` 9 → 14, `uagi` 14 → 9 ·
  Enchantress `ustr` 13 → 14, `uint` 20 → 21 · Archer `ustr` 9 → 14, `uagi` 20 → 21, `uagp` 0.5 → 1.0, `uint` 13 → 9,
  `uinp` 1.0 → 0.5 · Cursed `ustr` 9 → 14, `uagi` 11 → 9, `uint` 22 → 21 · Bard `ustr` 13 → 14, `ustp` 1.0 → 0.75,
  `uint` 20 → 21, `uinp` 0.75 → 1.0 · Warlock, Knight, Soul Warden unchanged.
- Tier 2 (INT template 14 / 9 / 21, 0.9 / 0.6 / 1.5): Overlord, Warcrafter, The Seer, Keeper, Sorcerer, Prophet each
  `ustr` 7 → 14, `ustp` 0.75 → 0.9, `uagi` 5 → 9, `uagp` 0.5 → 0.6, `uint` 11 → 21, `uinp` 1.0 → 1.5 · Damned all six
  from stock to the same values, `upra` INT, `uhpm` stock → 1.
- Tier 2 STR / AGI: Rider `ustr` 12 → 21, `ustp` 1.0 → 1.5, `uagi` 5 → 14, `uagp` 0.5 → 0.9, `uint` 8 → 9, `uinp`
  0.75 → 0.6 · Defender `ustr` 28 → 21, `ustp` 1.0 → 1.5, `uagi` 12 → 9, `uagp` 0.75 → 0.6, `uint` 10 → 14, `uinp`
  0.5 → 0.9 · Fallen `ustr` 23 → 21, `ustp` 1.0 → 1.5, `uagp` 0.75 → 0.9, `uint` 8 → 9, `uinp` 0.25 → 0.6 · Paladin
  `ustr` 24 → 21, `ustp` 0.9 → 1.2, `uagi` 10 → 9, `uagp` 0.5 → 0.6, `uint` 16 → 14, `uinp` 0.85 → 1.2 · Wrath
  `ustr` 12 → 21, `ustp` 0.5 → 1.5, `uagi` 6 → 14, `uagp` 0.25 → 0.9, `uint` 10 → 9, `uinp` 0.4 → 0.6, `upra` INT →
  STR, `uhpm` 301 → 1 · Sniper `ustr` 9 → 14, `ustp` 0.75 → 0.9, `uagi` 20 → 21, `uagp` 1.0 → 1.5, `uint` 13 → 9,
  `uinp` 0.5 → 0.6 · Herald `ustr` 13 → 14, `ustp` 1.0 → 0.9, `uagi` 20 → 21, `uagp` 0.75 → 1.5, `uinp` 0.5 → 0.6.

Follow-ups when applied: `PRIMAL_SHARE` 0.25 and the 766 HP assertion (Wrath); autotests that read hero stats
(`balance`, `tier2_rev2_melee`, `stats_profession_swap`) on the next run; `python3 tools/vault_export.py` if the vault
shows hero stats; a Changelog line (player-visible). Not in scope, noticed: `H00N` Rider has no `ua1t`/`ua1s`/`ua1d`
(stock Paladin attack), `H02L` attack fields are stock Jaina.

## 4. Open questions for the owner

1. Tier-1 template: apply in full (shape fixes for 8 tier-1 heroes, totals unchanged), or only the clear bugs (Archer,
   Bard, Berserk gains)? **Default: full**, the HP / mana changes are within ±130 at 40.
2. Tier-2 growth 3.0 per level (+33 % over tier 1). **Default: 3.0**; 2.75 if the swap jump (+19.5 primary) feels too
   big in play.
3. Wrath: move to the standard template and halve Primal Balance (0.5 → 0.25 attack per stat point), or keep its
   special low growth? **Default: standard template + 0.25**: same attack, skills and HP grow like every tier 2.
4. Herald (INT 60 → 32 at the swap, -138 mana) and Fallen (INT -11): accept the drop as the cost of the role change?
   **Default: accept**; if the Herald runs dry, raise his `umpm` instead of INT.
