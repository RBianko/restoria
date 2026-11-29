# Profession skill levels

Owner decision 2026-11-29: profession skills grow only through skill books, up to level 5 (book tier n raises a skill
from n - 1 to n: `I02Y` 2, `I035` 3, `I037` 4, `I038` 5). Every profession skill has 5 data levels.

Values marked `*` were added on 2026-11-29 by extrapolating the existing progression (the step between the last two
existing levels, repeated); everything else was already in the object data. Tooltips (`atp1` "Level n of 5", `aub1`)
were rewritten to the same numbers; levels 1-4 end in "Upgraded with Spellbooks.", level 5 does not. Columns: key
effect, then cooldown (cd, s) and mana where they exist. Review the starred numbers.

| Profession | Skill | Key value | L1 | L2 | L3 | L4 | L5 | Other |
|---|---|---|---|---|---|---|---|---|
| Berserk | A012 Rage Strike | bonus damage (20 % chance) | 50 | 75 | 100 | 125* | 150* | passive |
| Berserk | A00V Weakening Scream | armor reduction | 5 | 7 | 10 | 13* | 16* | 5 s, cd 15, mana 10/15/20/25*/30* |
| Berserk | A013 Rage of the Berserker | attack speed | +20 % | +30 % | +40 % | +50 %* | +60 %* | +10 % MS, +10 % damage taken, 10 s, cd 15 |
| Shaman | A00T Lightning Strike | damage (script) | 1×INT+100 | 1.5×INT+150 | 2×INT+200 | 2.5×INT+250* | 3×INT+300* | formula in `shaman.lua`; cd 7, mana 20/25/30/35*/40* |
| Shaman | A01R Combat Balance | HP/s | 10 | 15 | 20 | 25* | 30* | 10 s, cd 15, mana 20/25/30/35*/40* |
| Shaman | A017 Inspiration | damage bonus | 25 % | 30 % | 35 % | 40 %* | 45 %* | 30 s, cd 8, mana 15/20/25/30*/35* |
| Warlock | A01I Curse | damage / slow | 100 / 30 % | 125 / 30 % | 150 / 30 % | 175 / 40 % | 200 / 40 % | cd 7/7/7/7/6 |
| Warlock | A01J Magic of Darkness | damage | 100 | 150 | 200 | 250 | 300* | stun 2 s, cd 12, mana 25..40, 45* |
| Warlock | A01K Deception of Death | damage / self-heal | 150 / 75 | 200 / 100 | 250 / 125 | 300* / 150* | 350* / 175* | heal = 50 + 25 × level (script); cd 12, mana 40/55/70/85*/100* |
| Enchantress | A016 Magic of Light | heal | 100 | 125 | 150 | 175 | 200 | cd 6/5/5/4/4 |
| Enchantress | A01O Stream of Light | heal (3 targets) | 100 | 125 | 150 | 175 | 200* | cd 10, mana 40..55, 60* |
| Enchantress | A01P Magical Gift | MP/s | 6 | 8 | 10 | 12* | 14* | 5 s, cd 20, mana 30/40/50/60*/70* |
| Knight | A009 Shield Strike | damage / stun | 50 / 0.5 s | 75 / 1 s | 100 / 1.5 s | 125 / 2 s | 150 / 2.5 s | cd 12 |
| Knight | A008 Steel Armor | armor | 5 | 7 | 9 | 12 | 15* | passive |
| Knight | A00Q Call of Courage | ally armor | 5 | 7 | 10 | 13* | 16* | 7 s, cd 15, mana 30/40/50/60*/70* |
| Battle Druid | A01B Druid Armor | damage blocked (25 %) | 7 | 9 | 11 | 13 | 15 | passive |
| Battle Druid | A01D Battle Fury | damage | 100 | 125 | 150 | 175 | 200* | stun 1 s, cd 18, mana 10..25, 30* |
| Battle Druid | A01E Spirit of Struggle | strength | 10 | 15 | 20 | 25* | 30* | passive |
| Druid | A00R Regeneration | total heal over 7 s | 150 | 180 | 220 | 260 | 300* | data was 100/150/200/250, now the tooltip's numbers; cd 15/15/14/12/10*, mana 30/40/50/65/80* |
| Druid | A01H Storm Magic | damage | 150 | 200 | 250 | 300 | 350 | data was (default)/150/200/250/(none), now the tooltip's; stun see below |
| Druid | A00W Magic of the Forest | damage per second | 20 | 30 | 40 | 50* | 60* | 5 s, cd 15, mana 45/55/65/75*/85* |
| Mage | A01M Fire Magic | damage over 3 s | 150 | 180 | 210 | 240 | 270 | cd 8 |
| Mage | A01G Ice Magic | damage | 100 | 125 | 150 | 175 | 200 | 10 % slow 1.5 s, cd 8 |
| Mage | A018 Regeneration of Magic | MP/s | 0.05 | 0.1 | 0.15 | 0.2* | 0.25* | passive |
| Archer | A01N Arrow Fan | arrows / damage | 3 / 50 | 4 / 65 | 5 / 80 | 6 / 100 | 7 / 120 | cd 7/7/7/7/6 |
| Archer | A01L Archery | bonus attack damage | 20 % | 25 % | 30 % | 35 % | 40 %* | passive |
| Archer | A01F Spiked Net | damage per second | 50 | 75 | 100 | 125* | 150* | 1.5 s, cd 15, mana 15/20/25/30*/35* |
| Cursed | A01C Death Scream | damage | 100 | 125 | 150 | 175 | 200 | cd 10 |
| Cursed | A019 Scream of Terror | attack reduction | 10 % | 15 % | 20 % | 25 % | 30 %* | 3 s, cd 10, mana 10..25, 30* |
| Cursed | A01A Obsession | silence | 2 s | 2.5 s | 3 s | 3.5 s* | 4 s* | mana 10/15/20/25*/30* |
| Bard | A015 Hiking Aura | move speed | 6 % | 8 % | 10 % | 12 % | 14 %* | passive |
| Bard | A00S Cleansing Intelligence | cooldown | 12 | 10 | 8 | 6* | 4* | data was 15/10/5, now the tooltip's 12/10/8 |
| Bard | A05T Wind Walk | move bonus / backstab / duration | 10 % / 40 / 20 s | 40 % / 70 / 35 s | 70 % / 100 / 50 s | 100 %* / 130* / 65 s* | 130 %* / 160* / 80 s* | copy of stock `AOwk` (levels 1-3 = stock values read in game); cd 5, mana 75 |

Open questions for the owner:
- A01H Storm Magic: the tooltip promises a 1/2/3/4/5 s stun, the data stuns 1 s at every level (left as is: a 5 s stun on
  a 7 s cooldown looked unintended).
- A05T Wind Walk level 5 moves +130 % (the engine caps move speed at 522).
- A00S Cleansing Intelligence: mana is 30/15 at levels 1-2 and the base ability's default from level 3 on (not touched).
