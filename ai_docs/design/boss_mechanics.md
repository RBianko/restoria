# Boss mechanics redesign: Cospar, Askara, Cronk, Balar

Design draft, 2026-11-30, written while the owner was away; every decision marked **(D)** is the designer's and is listed again under "Open questions". Reviewed the same night by the orchestrating session: failure damage moved from absolute numbers to shares of max HP, Balar's shell and Avalanche resized to the measured hero numbers, a per-mirror reflect cap added. Not implemented. Owner-facing summary: Claude Docs project page, tab "Механики боссов — черновик".

Scope. The owner asked for custom mechanics "for every boss from the bandits' boss up", on the example of Amatista and Noaru. The bandits' boss is **Cospar, Bandits Lord** (`n000`, level 35, Bandit Camps; `alfa_bosses.md`, `systems/bosses.md`). So this spec covers Cospar (35), Askara (37), Cronk (41) and Balar (45). Vulfern, Bernaoz, Taro'zulag, Amatista and Noaru stay as they are.

## Principles used
Short list from raid design practice (WoW/FFXIV encounters, WC3 boss maps), applied below:
- One signature mechanic per boss that players remember and talk about; 2–3 supporting abilities; a soft enrage that speeds up the same mechanics instead of a hard timer.
- Every dangerous ability is telegraphed on the ground or on the target for at least 1.5 s, and the answer is a movement or a target choice, never reading chat.
- A job for every role: the tank positions the boss, damage dealers switch targets or burst, the healer covers the cost of a mistake, everyone moves.
- Success is rewarded (a vulnerability window), failure costs HP or heals the boss; one mistake by one player should hurt, not wipe, except where noted.
- Party size scales the mechanic (more targets, more circles), not only the numbers.
- Each boss asks something different: Cospar = use the arena against the boss; Askara = discipline (spread pairs, stop attacking, get out); Cronk = dodge and facing, and kill two adds together; Balar = stack to share damage, and burst through a shield.

## Balance frame and reference numbers
- Boss HP: `Boss.maxHp(level, n)` = 20 × (20 L + 60) × (n + 1) / 2 (Cospar 30 400, Askara 32 000, Cronk 35 200, Balar 38 400 for three players). Bench (Claude Docs "Баланс", 2026-11-29, three heroes at one-player HP): party DPS 109–126, kills in 132–182 s; at three-player HP that is 4–5 min. Mechanics below add vulnerability windows worth about 10–15 % of the fight; the HP factor itself is an owner decision after the play test (backlog).
- Boss damage to heroes from scripts uses `Damage.deal(boss, hero, amount, Damage.ELEMENTAL)`: armor ignored, so tank armor (Knight ~42 at L37–42) does not erase mechanics. `Difficulty.onBeforeDamage` already scales it by `hostileDamage` (×1.0 for 3–4 players, ×1.2 for 7), so tuning numbers are written for three players and need no per-player code.
- Hero HP at levels 33–42 (bench 2026-11-30, level 25 gear, the best the map has until the Frozen Valley items exist): casters 711–876, Archer 641–731, Berserk 1381–1516, Knight 1806–1941. Gear will move these numbers, so **failure damage is a share of the victim's max HP** (`Boss.hit` takes a share), which stays right whatever the heroes wear and hurts a tank as much as a caster. Absolute numbers are used only where the mechanic needs them: damage split between heroes (Avalanche) and the shield pool (Ice Shell), both written against a soft hero of ~800 HP and a party of three; retune them with the items block.
- Landed elemental damage: `libs.md` says the "Spells" row is ×0.85 against heroes, `bosses.md` says Balar's 250 nova lands in full. Every damage test logs the landed amount (as `balar_frost_nova` does); tuning numbers here are the intended landed amounts, adjust the dealt value once measured.
- Owner rules kept: at most 2 adds per wave and 2 waves per fight; no new object data where a dummy, a stock unit or an effect will do; every mechanic has an autotest; resets clean everything.
- "Heroes" below always means living user heroes, pets (`U002`) excluded, within `range` of the boss (default 1400, inside the 1500 leash), as `Boss.countHeroesInRange` counts them. `n` = that count at cast time.

---

## Cospar, Bandits Lord (L35, Bandit Camps, open world)

Theme: the lord of the bandit camps fights dirty: black-powder charges, crossbowmen on the ridges, his own Shockwave and war cries. The party learns to turn his tools against him.

Keep: Command Aura (`ACac`), Inner Fire (`ACif`), stats, leash, respawn; Shockwave stays but is scripted with a precast (below; the stock `ACsh` is gone from the unit). Drop: the 50 % Bandit + Burgal add phase (replaced by Ambush, which still stays within 2 waves × 2 adds).

Phase plan:
| Phase | From | What changes |
|---|---|---|
| 1 | 100 % | Powder Charges every 22 s; Shockwave every 13 s, kept clear of the throws |
| 2 | 60 % | Ambush wave 1 (2 crossbowmen) |
| 3 | 30 % | Ambush wave 2; "Burn the camp": charges every 14 s, fuse 5 s |

### Signature: Powder Charges
- Seen: Cospar plays his "spell" animation and throws `2 + floor(n / 3)` charges (3 for three players, 4 for six or seven). Each lands with a dust puff and shows a goblin-mine model (`Units\Creeps\GoblinLandMine\GoblinLandMine.mdl` as a special effect, path to verify), a fizzing fuse spark on it and a red ground circle of radius 300. The last 2 s the circle flashes (second effect ring). Fuse 7 s.
- Placement: the first charge under a random hero that is not the boss's target, the others at random points 300–700 from the boss.
- Answers, any role:
  - Defuse: a hero stands within 120 of the charge for 1.5 s in total (polled every 0.1 s) and the fuse goes out (smoke puff, circle removed). Melee and ranged alike can do it.
  - Use it: the tank drags Cospar into the circle. If Cospar is within 300 when it blows, he takes 3 % of his max HP (`BossShares` key `chargeBoss`), is dazed for 3 s (paused, stun effect over the head) and takes +25 % damage for 6 s ("Exposed", red glow). The tank usually eats the blast too; that is the trade.
- Failure: every hero within 300 when the fuse ends loses 45 % of its max HP (`chargeShare`).
- Scaling: count by `n`; damage by `hostileDamage`.
- `tuning`: `chargeFirst = 8`, `chargeEvery = 22`, `chargeFuse = 7`, `chargeRadius = 300`, `chargeShare = 0.45`, `defuseRadius = 120`, `defuseTime = 1.5`, `dazeTime = 3`, `exposeTaken = 1.25`, `exposeTime = 6`; phase 3: `chargeEveryLate = 14`, `chargeFuseLate = 5`. Share: `BossShares.cospar.chargeBoss = 0.03`.
- Build: fight `every(chargeEvery)`; each charge is a Lua table `{x, y, fuse, standing}` plus `fight:effect` model/spark and a `BossFx.circle` (new helper). One fight `every(0.1)` ticks all live charges (defuse accounting, flash at 2 s, explode). Explosion: `Boss.heroesIn(x, y, r)` → `Boss.hit`; boss in range → `fight:pause(boss, dazeTime)` + `fight:modifier{unit = boss, taken = 1.25, seconds = 6}`. Events: `charge`, `charge_defused`, `charge_blast`, `cospar_dazed`.

### Ambush (60 % and 30 %)
- Seen: a war cry text over Cospar ("Ко мне, ребята!" floating text, 3 s), then 2 stock `nass` Assassins (ranged) drop in with a smoke effect on two ridge spots 800 from his home at ±60° from his home facing. They stand still (`holdposition`, move speed 0).
- Each crossbowman every 9 s takes aim at a random hero that is not the boss's target: a red beam (`AddLightningEx("AFOD", ...)` from shooter to target, moved every 0.1 s) for 4 s, then a bolt for 40 % of the target's max HP.
- Answers: kill them (HP = 600 for one player, 1200 for three: share `assassinLife` of the one-player base like the Noaru bird), or flinch them: damage equal to 25 % of a shooter's max HP during its aim breaks the shot (beam snaps, "aim_broken"). Ranged damage dealers' job; the healer covers a missed shot.
- `tuning`: `ambushDistance = 800`, `aimEvery = 9`, `aimTime = 4`, `aimShare = 0.40`, `flinchShare = 0.25`. Share: `BossShares.cospar.assassinLife = 600 / 15200` (base max HP).
- Build: phases `ambush1` (`atLife = 0.60`) and `ambush2` (`0.30`, also sets `fight.late = true` for the charge cadence); `fight:spawn("nass", ...)`, HP by script, `fight:lightning`; per-shooter `fight:every(aimEvery)`; damage accounting in `Damage.onAfter` keyed by shooter. Events: `ambush`, `aim`, `aim_broken`, `aim_hit`.

### Shockwave (as built 2026-11-30, branch `cospar-shockwave`)
Owner: "I never saw him use it; give it a precast of a couple of seconds so players can step away." Cause: the stock `ACsh` (level 1: 75 damage, 800 long, cooldown 8 s, 100 mana of 1000) was cast by the creep AI about every 8.5 s against moving heroes (measured in game; never against paused ones), with no warning, a 0.3 s cast point and the small Wand of Neutralization missile as its art (`amat` of the map's `ACsh`), and 75 is 4-10 % of a level 35 hero, so it went unnoticed.
- Seen: every 13 s (first at 14 s) Cospar stops, turns to a random hero within 800 that is not his target and freezes for 2 s while two red dotted lines mark a band 800 long and 250 wide from him towards that hero. Then he swings ("spell") and the stock Shockwave wave runs down the band at 1050/s.
- Answer: step out of the band during the 2 s; the line is locked when it appears. Failure: 30 % of max HP (`waveShare`, between the hunt path 0.25 and the aimed bolt 0.40; the stock 75 was too small to be worth a dodge). Each hero is hit once.
- Never with a volley: a wave that would still run within 1.5 s of the next throw waits until 1.5 s after it; a volley waits for a running wave; a dazed Cospar does not start one. In production the waves come 13-17 s apart.
- `tuning`: `waveFirst = 14`, `waveEvery = 13`, `waveWarn = 2`, `waveLength = 800`, `waveWidth = 125` (half width), `waveSpeed = 1050`, `waveShare = 0.30`, `waveGap = 1.5`. Events: `shockwave`, `shockwave_fire`, `shockwave_hit`, `shockwave_end`.
- Tests: `cospar_shockwave_data` (production numbers, no `ACsh`), `cospar_shockwave_cadence` (first at `waveFirst`, then `waveEvery`; 1.5 s after a volley that was due in its window), `cospar_shockwave_telegraph_hit` (2.00 s precast, first hit 2.31 s after the telegraph, heroes in the band hit once for 0.30 x 0.7 = 0.21 of max HP with one player, a hero moved 400 aside during the precast untouched, hold released), `cospar_shockwave_reset_clears` (leash reset and death during the precast: no edges, holds or fire left); plain `boss_kits_test.lua` (`Cospar.inBand`, `Cospar.waveDelay`, 250 s of the production schedule never overlap a throw).

### Tests (`autotest/tests/bosses.lua`, short tuning)
- `cospar_charges_volley` (`chargeFirst = 0.5`, `chargeEvery = 30`, `chargeFuse = 2`): one hero, 2 charges, `charge_blast` × 2 after ~2 s, hero inside a circle loses ~45 % of its max HP, hero outside takes nothing.
- `cospar_charge_defuse`: hero moved onto a charge, 1.5 s later `charge_defused`, no blast damage.
- `cospar_charge_dazes_boss`: boss moved onto a charge; blast → boss life drops 3 % of max, `cospar_dazed`, boss paused, a test hit lands ×1.25; after `dazeTime` unpaused.
- `cospar_ambush_phases`: 0.61 → 0.59: two `nass` at the ridge spots; `aim` then `aim_hit` on the hero (`aimEvery = 1`, `aimTime = 1`); a second run damages a shooter by 25 % during aim → `aim_broken`, no hit; 0.29 → two more, cadence switches to late.
- `cospar_reset_clears_all`: leash reset mid-fuse and mid-aim: no charge effects, circles, beams or `nass` left (0.5 s later), boss not paused, no damage modifier; plus the existing respawn test.

---

## Askara, The Demoness Supreme (L37, Frozen Valley, open world)

Theme: a demoness of torment (`ndqp`, Maiden of Pain-type model). She binds souls together and feeds on their pain; striking her at the wrong moment hurts the striker.

Keep: stats, leash, respawn, the silence (moved into Wail of Suffering, including the scripted `BNsi` trimming). Drop: the 12 s silence on her current target and the 50 % Eredar Warlock add.

Phase plan:
| Phase | From | What changes |
|---|---|---|
| 1 | 100 % | Soul Link every 30 s, Wail every 20 s |
| 2 | 50 % | Mirror of Pain every 25 s joins |
| 3 | 20 % | "Supreme Torment": Soul Link every 18 s, break distance 550 |

### Signature: Soul Link
- Seen: Askara raises her hands (spell animation, purple flash); two heroes get a purple spirit chain between them (`AddLightningEx("SPLK", ...)`, moved every 0.1 s) and a Possession-style effect overhead. Prefer heroes that are not her target; with 5+ heroes, 2 pairs.
- Answer: the pair must stretch the chain: move more than 650 apart at any moment within 8 s. The chain snaps (both lose 10 % of max HP, glass-shatter effect). Melee and ranged both can; the tank is never linked while another pair exists.
- Failure: still linked after 8 s → Torment: both lose 45 % of max HP, Askara heals 2 % of her max HP per linked hero (`Heal.apply`, shows a green number).
- Solo or two heroes **(D)**: with one hero, the chain goes to a Shade anchor (effect at a random point 300 from the hero); the hero must move 650 away from the anchor. With two heroes the only pair is linked even if one is the target.
- `tuning`: `linkFirst = 12`, `linkEvery = 30`, `linkTime = 8`, `linkBreak = 650`, `snapShare = 0.10`, `tormentShare = 0.45`; phase 3: `linkEveryLate = 18`, `linkBreakLate = 550`. Share `BossShares.askara.tormentHeal = 0.02`.
- Build: `Boss.pickHeroes(fight, {count = 2, avoidTarget = true})`, `fight:lightning`, `fight:every(0.1)` distance check, then `Boss.hit` / `Heal.apply`. Pure pair picking and pair counts in a plain-Lua test. Events: `link`, `link_snap`, `torment`.

### Wail of Suffering (replaces the target silence)
- Seen: Askara stops (`holdposition`) and channels 2 s: a dark ring of radius 500 around her (`BossFx.circle`, purple), Howl-of-Terror-style caster art.
- Answer: get out of 500 before it ends. The tank steps out too; she stays rooted for the 2 s.
- Failure: heroes within 500 lose 20 % of max HP and are silenced 3 s (the current `ANsi` dummy plus scripted `BNsi` trim, one dummy per hit hero).
- `tuning`: `wailFirst = 6`, `wailEvery = 20`, `wailCast = 2`, `wailRadius = 500`, `wailShare = 0.20`, `silenceFor = 3` (kept). Wail is skipped while a Torment is due within 1 s, so the two never land together.
- Events: `wail`, `wail_hit` (per hero).

### Mirror of Pain (from 50 %)
- Seen: 1.5 s warning (her model glows red: `SetUnitVertexColor` 255/80/80 plus a red shield effect on her chest), then 5 s of mirror (Spell Shield-type effect stays on).
- Answer: stop attacking and casting at her for 5 s; heal, reposition, kill time. A test of discipline that is the same for melee and ranged.
- Failure: each hero hit on her reflects 50 % of its damage back to the attacker as elemental damage, capped per hit at 12 % of the attacker's max HP and per mirror at 30 % of it (`mirrorHeroCap`): a DoT cast before the warning keeps ticking and its owner cannot stop it, so the total must stay survivable. Damage to her still lands, so greed is possible at a cost.
- `tuning`: `mirrorEvery = 25`, `mirrorWarn = 1.5`, `mirrorTime = 5`, `mirrorReflect = 0.5`, `mirrorCap = 0.12`, `mirrorHeroCap = 0.30`.
- Build: phase `mirror` (`atLife = 0.50`) starts `fight:every(mirrorEvery)`; `Damage.onAfter` handler for her unit while `fight.mirror` is true, source a user hero, deals `Damage.deal(boss, source, min(amount × 0.5, cap))` (nested damage is supported, `damage_nested_restores_outer`). Vertex colour restored on end and in `fight:onEnd`. Events: `mirror_warn`, `mirror`, `mirror_reflect`, `mirror_end`.

### Tests
- `askara_soul_link_snap` (`linkFirst = 0.5`, two extra heroes from `BT_ExtraHero`): `link` names two heroes, not her target; moving one 800 away → `link_snap`, both lost ~10 % of max HP, no torment.
- `askara_soul_link_torment` (`linkTime = 1`): heroes stay → `torment`, both lost ~45 % of max HP, boss life grew by 2 % of max per hero.
- `askara_solo_anchor`: one hero → chain to an anchor; moving away snaps it.
- `askara_wail` (`wailFirst = 0.5`): hero at 300 loses ~20 % of max HP and has `BNsi` for ~3 s; a hero at 800 takes nothing.
- `askara_mirror` (`mirrorEvery = 1`, `mirrorWarn = 0.2`): a hero hit on her during the mirror returns min(50 %, 12 % max HP) to the hero, a string of hits stops returning at 30 % of max HP; before and after: nothing.
- `askara_reset_clears_all`: reset mid-link and mid-mirror: no lightning, no colour tint, no reflect after reset; the existing respawn test.

---

## Cronk, Hound of the Hounds (L41, Frozen Valley, open world)

Theme: the leader of the spirit hounds (Greater Spirit Beast model): he hunts one prey, breathes frost, and his pack fights as a pair.

Keep: stats (attack cooldown 0.8), leash, respawn, the two wolf phases at 66 % and 33 % with the same HP share (`wolfLife`). Drop: nothing; the wolves get the Bound Pack rule.

Phase plan:
| Phase | From | What changes |
|---|---|---|
| 1 | 100 % | The Hunt every 20 s, Frost Breath every 14 s |
| 2 | 66 % | Bound Pack wave 1 (2 wolves) |
| 3 | 33 % | Bound Pack wave 2 |
| 4 | 20 % | "Blood Frenzy": The Hunt every 12 s |

### Signature: The Hunt
- Seen: Cronk howls (stock roar art at his feet), the Prey gets a red mark overhead. The Prey is the farthest hero within 1400 other than his target (his target if alone). A trail of 8 frost effects draws the line from Cronk to the Prey and follows the Prey for 2 s; then it locks (effects swap to a red variant) for 0.8 s; then Cronk leaps along the locked line in 0.4 s.
- Answer: the Prey sidesteps after the lock (250 is enough); everyone else steps off the line. Ranged prey must keep moving; melee rarely is the prey.
- Failure: heroes within 150 of the path lose 25 % of max HP; heroes within 250 of the landing lose 50 % and are slowed 40 % for 3 s.
- Success: a leap that hits no hero leaves him Winded: rooted 3 s, takes +25 % damage for 6 s (heavy breathing effect).
- `tuning`: `huntFirst = 10`, `huntEvery = 20`, `huntRange = 1400`, `huntTrack = 2`, `huntLock = 0.8`, `leapTime = 0.4`, `pathWidth = 150`, `pathShare = 0.25`, `landRadius = 250`, `landShare = 0.50`, `slowFor = 3`, `slowBy = 0.4`, `windedTime = 3`, `windedTaken = 1.25`, `windedFor = 6`; phase 4: `huntEveryLate = 12`.
- Build: `fight:run` coroutine (track, lock, leap); `BossFx.line` effects; leap = `SetUnitPathing(boss, false)` and `SetUnitX/Y` steps every 0.03 s, pathing back on landing and in `fight:onEnd`; path hits from the pure `BossGeo.distToSegment`. Slow = scripted `SetUnitMoveSpeed` with restore (fight-owned). Events: `hunt` (prey), `hunt_lock`, `hunt_hit`, `hunt_miss`.

### Frost Breath
- Seen: 1.5 s warning: a 90° cone of length 450 in front of Cronk drawn with frost effects (5 rays × 3 points), Cronk rears up.
- Answer: only the tank stays in front; everyone else stands behind or at his sides. The tank keeps him facing away from the group.
- Failure: heroes in the cone lose 45 % of max HP; his current target loses 10 % (it cannot leave).
- `tuning`: `breathFirst = 7`, `breathEvery = 14`, `breathWarn = 1.5`, `breathAngle = 90`, `breathLength = 450`, `breathShare = 0.45`, `breathTargetShare = 0.10`. The facing is read when the warning starts and kept (he is told to hold position for 1.5 s), so the telegraph is honest.
- Build: `BossGeo.inCone` (pure, plain-Lua test), `fight:after`. Events: `breath`, `breath_hit`.

### Bound Pack (66 % and 33 %)
- Seen: as today, 2 Dire Frost Wolves beside him, now joined by a blue chain (`AddLightningEx("LEAS", ...)`).
- Rule: when one wolf dies, the chain snaps and the other wolf glows; if the other is still alive 10 s later, the dead one comes back at 50 % HP beside it.
- Answer: split damage so both die within 10 s of each other. Melee on one, ranged on the other works; so does bringing both low first.
- Success: both dead within 10 s → Cronk lets out a Grieving Howl: +20 % damage taken for 10 s.
- `tuning`: `packRevive = 10`, `packReviveLife = 0.5`, `griefTaken = 1.2`, `griefFor = 10`. Wolf HP share unchanged (1800 each for one player, 3600 for three, set on 2026-11-30 after the owner found 6336 too thick); a wave is 7200 HP for three players, so if the play test shows a wave taking over ~30 s, halve `wolfLife` rather than drop the rule.
- Build: existing `callWolves` plus pair bookkeeping in the existing death handler; a revive is a new `fight:spawn` (old corpse left to decay). Revives are limited to 2 per wave **(D)**, so a party that cannot burst still finishes. Events: `pack_revive`, `pack_broken`.

### Tests
- `cronk_hunt_prey_and_miss` (`huntFirst = 0.5`, two heroes at 300 and 900): `hunt` names the far one; moving it 400 sideways after `hunt_lock` → `hunt_miss`, boss rooted, a hit lands ×1.25.
- `cronk_hunt_hit`: prey stays → it lost ~50 % of max HP and its move speed is lower for ~3 s, then restored.
- `cronk_breath_cone`: heroes in front (non-target) and behind; only the front one loses ~45 % of max HP.
- `cronk_pack_revive` (`packRevive = 1`): kill one wolf, wait 1.5 s → `pack_revive`, a wolf at half HP.
- `cronk_pack_broken`: kill both within 1 s → `pack_broken`, a hit on Cronk lands ×1.2.
- `cronk_reset_clears_all`: reset mid-leap: pathing on, move speeds restored, no trail, chain or wolves left. Existing `cronk_phase_wolves`, `cronk_reset_clears_wolves`, respawn tests stay.

---

## Balar, Ice Berserk (L45, Frozen Valley, open world, the zone's last boss)

Theme: a frost-bound berserker (blue Felguard). He freezes himself to build up a killing blow and brings the glacier down on the party. The finale asks for teamwork in two opposite ways: stand together, and hit together.

Keep: stats, stock `Acht` Howl of Terror, `ACce` Cleaving Attack, `ACvp` Vampiric Aura, Frost Nova on the target every 15 s (the tank-buster), the enrage at 30 % (attack speed ×1.5 with restore). Drop: nothing.

Phase plan:
| Phase | From | What changes |
|---|---|---|
| 1 | 100 % | Frost Nova, Avalanche every 18 s |
| 2 | 75 % | Ice Shell 1 |
| 3 | 50 % | Ice Shell 2 |
| 4 | 30 % | Enrage (kept), Avalanche every 12 s |
| 5 | 25 % | Ice Shell 3 |

### Signature: Ice Shell
- Seen: Balar roars, freezes into an ice block (Freezing Breath / ice block effect on him), stands still and channels 8 s. A floating number over him shows the shell left (`ЛЁД 64 %`, text tag updated every 0.2 s, visible to everyone in the world, not chat); a frost ring around him grows each second.
- Answer: everyone bursts the shell. Shell = 400 × heroes within 1200 (at least 2): 1200 for three heroes, i.e. 150 party DPS for 8 s. The boss HP (38 400 for three in the 90–180 s target) assumes ~210–430 party DPS, and after the 2026-11-30 skill retune one Mage volley is 500–1100, so a smaller shell would break before anyone notices it; 400 per hero asks every hero to turn to the boss for most of the channel. Damage to Balar goes into the shell, not his HP.
- Success: Shattered: he is stunned 4 s (paused, ice-shards effect) and takes +30 % damage for 8 s.
- Failure: Glacial Shatter: every hero within 1500 loses 55 % of max HP and is frozen 2 s (paused, ice effect); the leftover shell is gone.
- `tuning`: `shellPerHero = 400`, `shellMinHeroes = 2`, `shellRange = 1200`, `shellCast = 8`, `shatteredStun = 4`, `shatteredTaken = 1.3`, `shatteredFor = 8`, `shatterShare = 0.55`, `freezeTime = 2`. Frost Nova and Avalanche pause while he channels.
- Build: phases `shell75`, `shell50`, `shell25`; `fight:shield{unit = boss, amount = ...}` (new helper: `Damage.onBefore` drains the pool and zeroes the hit); `fight:textTag`; `fight:pause` for the boss and the frozen heroes (unpause guaranteed in `fight:onEnd`). Events: `shell`, `shell_broken`, `glacial_shatter`.

### Avalanche
- Seen: a white circle of radius 280 under a random hero that is not his target (two circles with 5+ heroes), with falling-snow effects; 3 s later ice blocks crash down.
- Answer: stack. Damage 1000 (`avalancheTotal`, absolute because it is shared) is split equally between all heroes inside: alone 1000 (kills a soft hero of ~800 HP, a Knight of ~1900 survives), two 500 each, three 333 each. The tank can solo-soak if Balar is close enough; that is a valid call.
- `tuning`: `avalancheFirst = 9`, `avalancheEvery = 18`, `avalancheWarn = 3`, `avalancheRadius = 280`, `avalancheTotal = 1000`; phase 4: `avalancheEveryLate = 12`.
- Build: `BossFx.circle`; split from the pure `BossGeo.split(total, count)`; `Boss.hit`. Events: `avalanche`, `avalanche_hit` (count).

### Tests
- `balar_shell_absorbs_and_breaks` (`shellCast = 3`): 0.76 → 0.74 with two heroes: `shell` with 800; damage does not change his life; 800 more → `shell_broken`, boss paused 4 s (shortened), a hit lands ×1.3.
- `balar_shell_fails`: no damage for `shellCast` → `glacial_shatter`, hero lost ~55 % of max HP, paused, unpaused after `freezeTime`.
- `balar_avalanche_split` (`avalancheFirst = 0.5`): one hero alone takes ~1000 (hero invulnerability off, life topped up first); with two extra heroes stacked each takes ~333.
- `balar_reset_mid_shell`: reset during the shell: boss not paused, no text tag, no shield on the next fight, heroes not paused. Existing `balar_frost_nova`, `balar_enrage_once`, `balar_reset_restores_cooldown`, respawn tests stay.

---

## Implementation order and effort

1. **Core helpers, block "B5" (~1 day with tests).** In `core/boss.lua` or a new `core/boss_fx.lua` (list it in `build_order.txt` after `boss.lua`):
   - `fight:onEnd(fn)`: generic cleanup run on reset and death (before the hook). Everything below registers itself here, so a reset cleans lightning, images, text tags, pauses, colours, speeds and damage modifiers the way it already cleans units and effects.
   - `fight:lightning(code, a, b)`: `AddLightningEx` between two units (or a unit and a point), moved every 0.1 s by one fight timer, `DestroyLightning` on end.
   - `BossFx.circle(fight, x, y, radius, seconds, style)`, `BossFx.line(...)`, `BossFx.cone(...)`: ground telegraphs. First choice a `CreateImage` of `ReplaceableTextures\Selection\SpellAreaOfEffect.blp` (and `_undead`/`_orc` tints) scaled to the radius; fallback a ring of N special effects every 60 units of circumference. Pick by an engine-fact probe (below).
   - `fight:textTag(unit, fn, every)`: world text over a unit refreshed by `fn`, destroyed on end.
   - `fight:pause(unit, seconds)`: `BlzPauseUnitEx(u, true)` with a counted release; `fight:onEnd` releases whatever is still held.
   - `fight:modifier{unit, taken, seconds}` and `fight:shield{unit, amount}`: one `Damage.onBefore` registry for boss units (multiplier, absorb pool).
   - `Boss.heroesIn(x, y, r)` (list form of `countIn`), `Boss.pickHeroes(fight, opts)` (random, farthest, avoid target), `Boss.hit(fight, heroes, share)` (elemental `Damage.deal` from the boss for `share` of each hero's max HP, corrected for the landed ratio the probe measures; `Boss.hitFlat(fight, heroes, amount)` for split damage; both emit `<what>_hit` with the count for tests), and `fight.target` tracked in the core (`Events.onUnit(ATTACKED)` for every bound boss; Askara, Cronk and Balar have a copy each today).
   - Pure `BossGeo` (`distToSegment`, `inCone`, `split`, pair picking) with plain-Lua tests in `tests/`.
   - Autotest helper `BT_ExtraHero(typeCode, x, y)`: a hero for `Player(0)` (counts as a user hero), invulnerable unless the test says otherwise, removed after the test.
2. **Engine-fact probes** in `autotest/tests/engine_facts.lua` before the bosses: image circle visible and removable; `BlzPauseUnitEx` nesting (two pauses, one release → still paused?); `MoveLightningEx` on a moving unit; `SetUnitX/Y` with pathing off keeps the unit's attack target; landed `Damage.ELEMENTAL` on a hero (×0.85 or full).
3. **Cospar** (~0.5 day), 4. **Askara** (~0.75 day), 5. **Cronk** (~0.75 day), 6. **Balar** (~0.75 day): one boss per session, in level order (players meet them in that order). Each ends with build, `tools/test.py`, `--only` autotests of that boss, docs (`systems/bosses.md`, `alfa_bosses.md`) and backlog updated.
7. **Play test with three players**, then tune: fail damage, cadences, the shell size, and the boss HP factor together.

Total: ~4–4.5 days.

## Riskiest engine assumptions
- Ground circles by `CreateImage`: images need the right type and `SetImageRenderAlways`; if they do not render reliably, the effect-ring fallback costs ~20–30 effects per circle (fine for 3–4 circles at once).
- `BlzPauseUnitEx` keeps an internal counter; an unbalanced pause leaves a hero frozen after a reset. All pauses go through `fight:pause`.
- Leap by `SetUnitX/Y` with pathing off: the unit can end inside a cliff or doodad; land on the nearest pathable point (`IsTerrainPathable` check, else stop short).
- Reflect damage nested inside `Damage.onAfter`: supported up to depth 8; reflected hits must not trigger another reflect (source is the boss, not a hero, so they do not).
- Model paths (goblin mine, ice block, shards) are written from memory and must be checked in game; any missing model just shows nothing.
- Share-of-max-HP damage: the dealt amount must be divided by the landed ratio (elemental on heroes, `hostileDamage`) or a 45 % hit lands as 38 %; one probe, one constant.
- `hostileDamage` scaling applies to `Damage.deal` from the boss (source owner is Neutral Aggressive, an enemy of the user): yes by `Difficulty.hostileScale`, but confirm in the first damage test.

## Open questions for the owner
1. Cospar's 50 % bandit adds become two crossbowman waves at 60 % and 30 % (still 2 × 2 adds). OK? **(D: yes)**
2. Askara loses the target silence and the Eredar Warlock add; the silence lives on inside Wail of Suffering. OK? **(D: yes)**
3. Mirror of Pain reflects damage to the attacker (max 12 % of his HP per hit). Too punishing for new players? **(D: keep, it is announced 1.5 s ahead)**
4. A lone hero in Balar's Avalanche dies unless he is the tank. Acceptable for the last boss of the zone? **(D: yes)**
5. Floating text over a boss (Balar's shell %) is the only on-screen number. Fine, or prefer a pure visual (ice cracks)? **(D: text)**
6. Solo or duo: mechanics keep working (Askara links to an anchor), but the map is balanced for three. Do we care about solo kills of these bosses? **(D: possible, not tuned)**
7. Boss HP factor: with ×2 HP for three players these fights last 4–5 min by the bench; mechanics add ~10–15 % burst windows. Lower `bossHp` after the play test, or keep long fights? **(D: decide after the play test)**
8. Custom models or units (a real powder keg, a crossbowman with a crossbow) would read better than stock ones but need new object data. Worth it later? **(D: stock first)**
