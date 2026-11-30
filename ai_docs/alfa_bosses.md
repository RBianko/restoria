# Alfa 0.9 bosses

Owner decisions 2026-11-29. Built on `core/boss.lua` (see `boss_framework.md`, `systems/bosses.md`). One boss per session, in the order below; tick it off here and in `handoff.md`.

Status legend: `[ ]` open, `[~]` in progress, `[x]` done.

## Common rules
- Open-world bosses: `leash = {radius = 1500, after = 10}`, `respawn = 240`, a new home rect per boss created with wc3-forge at the preplaced position.
- Add the boss rawcode to the creep respawn exclusion list (`systems/creep_respawn.lua`), otherwise the creep system respawns it as a normal creep next to the `Boss.respawn` copy.
- **No loot for now** (owner): no `loot`, no drop table. Loot comes with the items block.
- **Few adds** (owner): at most 2 adds per wave, at most 2 waves per fight.
- Prefer no new object data for abilities: scripted damage/effects or a dummy casting a stock ability. New object data only through the wc3-forge + `objedit repair` route in `CLAUDE.md`.
- Stat changes through `python -I tools/objedit.py`; `objedit diffgit . HEAD` must show only the intended fields.
- Every mechanic gets an in-game autotest in `autotest/tests/bosses.lua` (`<boss>_<behaviour>`), plus reset and respawn tests like Vulfern's.

## Stats
Frozen Valley (former Ice Hills) is the 35-45 zone, so its bosses sit above Cospar; rescaled by block 1 of `frozen_valley.md` (Askara and Cronk lowered, the `Done` lines below keep the stats each boss shipped with).

| Boss | Rawcode | Level | HP | Damage (avg) | Armor |
|---|---|---|---|---|---|
| Cospar | `n000` | 35 (keep) | 3675 (keep) | 129 (keep) | 15 (keep) |
| Askara | `ndqp` | 37 | 4200 | 140 (130 + 2d9) | 16 |
| Cronk | `nsw3` | 41 | 5000 | 150 (140 + 2d9), cooldown 0.8 | 18 |
| Balar | `nfov` | 45 | 6500 | 180 (170 + 2d9) | 22 |

## [x] 1. Cospar "Bandits Lord" (Bandit Camps)
- Keeps its Shockwave, Command Aura, Inner Fire (Shockwave scripted with a 2 s line telegraph since 2026-11-30, `design/boss_mechanics.md`).
- Phase at 50 % life: calls 1 Bandit (`n00J`) and 1 Burgal (`n00K`) next to it; adds are fight-owned (removed on reset).
- Done: `src/bosses/cospar.lua`, home `gg_rct_CosparHome`, tests `cospar_phase_adds`, `cospar_reset_clears_adds`, `cospar_respawn_timer`.
- Redesign 2026-11-30 (branch `boss-mechanics`, `design/boss_mechanics.md`, autotests pass in game 2026-11-30, visuals not reviewed): the 50 % adds are gone; Powder Charges (signature: defuse, or drag Cospar in for a daze and +25 % damage taken) and two Ambush waves of 2 `nass` crossbowmen at 60 % and 30 % (aimed bolts, flinch by damage). Tests `cospar_charges_volley`, `cospar_charge_defuse`, `cospar_charge_dazes_boss`, `cospar_ambush_phases`, `cospar_reset_clears_all`, `cospar_respawn_timer`.

## [x] 2. Askara "The Demoness Supreme" (Frozen Valley)
- Every ~12 s silences its current target for 3 s.
- Phase at 50 % life: summons 1 shade add.
- Done: stats via `objedit` (`ulev` 45, `uhpm` 5500, `ua1b` 145 + `ua1d` 2 x `ua1s` 9 = avg 155, `udef` 18), `src/bosses/askara.lua`, home `gg_rct_AskaraHome`; silence = `h01T` dummy casting stock `ANsi`, trimmed by script to the target and 3 s; shade = stock Eredar Warlock `nerw` (level 40 in this map; the stock Shade `ushd` has no attack). Tests `askara_stats`, `askara_silences_target`, `askara_phase_shade`, `askara_reset_clears_shade`, `askara_respawn_timer`.
- Redesign 2026-11-30 (branch `boss-mechanics`, `design/boss_mechanics.md`, autotests pass in game 2026-11-30, visuals not reviewed): the target silence and the Warlock add are gone; Soul Link (signature: stretch the chain or take Torment, which heals her), Wail of Suffering (get out of 500; the silence lives on here), Mirror of Pain from 50 % (stop hitting her), "Supreme Torment" cadence from 20 %. Tests `askara_stats`, `askara_soul_link_snap`, `askara_soul_link_torment`, `askara_solo_anchor`, `askara_wail`, `askara_mirror`, `askara_phases`, `askara_reset_clears_all`, `askara_respawn_timer`.

## [x] 3. Cronk "Hound of the Hounds" (Frozen Valley)
- Phases at 66 % and 33 % life: 2 wolves each.
- Done: stats via `objedit` (`ulev` 45, `uhpm` 5000, `ua1b` 130 + `ua1d` 2 x `ua1s` 9 = avg 140, `udef` 16, `ua1c` 0.8 s instead of the stock 1.0), `src/bosses/cronk.lua`, home `gg_rct_CronkHome`; stock `nsw3` has no Summoned classification, nothing to clear. Wolves = stock Dire Frost Wolf `nwwd` (plain creep, no timed life), HP raised to 1800 and base damage to 70 by script at spawn. Tests `cronk_stats`, `cronk_phase_wolves`, `cronk_reset_clears_wolves`, `cronk_respawn_timer`.
- Redesign 2026-11-30 (branch `boss-mechanics-2`, `design/boss_mechanics.md`, autotests pass in game 2026-11-30, visuals not reviewed): The Hunt (signature: tracked, locked and leapt line on the farthest hero; sidestep after the lock or take the landing and a slow; a leap that hits nobody leaves him Winded), Frost Breath (honest 90 degree cone, telegraphed 1.5 s), Bound Pack (the two wolf waves are chained; a lone dead wolf comes back at 50 % after 10 s, at most twice per wave; both dead within 10 s = Grieving Howl, +20 % damage taken), Blood Frenzy hunt cadence from 20 %. Tests `cronk_hunt_prey_and_miss`, `cronk_hunt_hit`, `cronk_breath_cone`, `cronk_pack_revive`, `cronk_pack_broken`, `cronk_reset_clears_all` on top of the ones above.

## [x] 4. Balar "Ice Berserk" (Frozen Valley)
- Frost Nova on a nearby hero every ~15 s.
- Phase at 30 % life: enrage, +50 % attack speed until reset or death. No adds.
- Done: stats via `objedit` (`ulev` 45, `uhpm` 6500, `ua1b` 170 + `ua1d` 2 x `ua1s` 9 = avg 180, `udef` 22); stock abilities `Acht`, `ACce`, `ACvp` kept. `src/bosses/balar.lua`, home `gg_rct_BalarHome`; Frost Nova = `h01T` dummy casting stock `ACfn` on the target hero (else nearest hero within 800) for the visual and slow, its own damage zeroed, the boss deals 250 elemental damage on the cast; enrage = attack cooldown 1.35 -> 0.90 s plus Bloodlust hand effects, the base cooldown restored on reset, death and respawn. Tests `balar_stats`, `balar_frost_nova`, `balar_enrage_once`, `balar_reset_restores_cooldown`, `balar_respawn_timer`.
- Redesign 2026-11-30 (branch `boss-mechanics-2`, `design/boss_mechanics.md`, autotests pass in game 2026-11-30, visuals not reviewed): Ice Shell at 75 / 50 / 25 % (signature: burst a 400-per-hero shield in 8 s for Shattered, +30 % damage taken, or take Glacial Shatter, 55 % of max HP and a 2 s freeze), Avalanche (stack to split 1000 damage; two circles with 5+ heroes; faster from 30 %); Frost Nova, the 30 % enrage and the stock abilities kept. Tests `balar_shell_absorbs_and_breaks`, `balar_shell_fails`, `balar_avalanche_split`, `balar_reset_clears_all` on top of the ones above.
