# Hero attack data from the model's stock unit (applied 2026-12-03)

Owner's request: move the World Editor attack data (animation damage point, backswing, projectiles) from the stock unit
whose model each profession hero uses; the heroes were made as copies of one stock hero (the Blood Mage `Hblm`, also
`Hpal` and `Hjai`) and kept its attack data, so swings and projectiles did not fit their models. Ops:
`tools/objops/feat-hero-attack-data_w3u.json` (173 sets on 29 heroes). Balance fields (cooldown, range, damage, attack
type, targets, acquisition, move speed, stats) are untouched.

## Source and method

- Stock values come from the installed game's CASC storage (`/Applications/Warcraft III`, read by
  `tools/stock_units.py` through wc3-forge's CascLib): `units/unitweapons.slk` (damage point `dmgpt1`, backswing
  `backSw1`, weapon type `weapTp1`, cast point / backswing), `units/unitskin.txt` and `units/*unitfunc.txt` (model `file`,
  `Missileart`, `Missilespeed`, `Missilearc`, `MissileHoming`, `blend`, `walk`, `run`), `units/unitweaponsskin.txt`
  (`weapType1` sound, `launchZ`, `impactZ`, swim Z) and `units/unitweaponsfunc.txt` (`launchX`, `launchY`). Field ids
  map to these columns through `units/unitmetadata.slk`. A custom map loads the balance layer
  `_balance/custom_v1.w3mod` over `unitweapons.slk` / `unitui.slk`; for the units here it only changes cast points and
  cooldowns (`Hblm` cast 0.5 / 1.0 → 0.3 / 2.4, `hmpr` cast 0.4 → 0.5, `Hpal` cooldown 2.0 → 2.2), and the tool reads it.
- Classic (SD) values: the game here runs `hd=0` and the heroes use classic model paths. A few stock units have HD-only
  overrides (`launchZ:hd`, `walk:hd`); a value set in the map replaces both, so HD players get the SD numbers.
- Model → stock unit by the `file` column only (case-insensitive, `.mdl` dropped). `fileVerFlags` > 0 means the
  expansion model is the file plus `_V1`: `Sorceress_V1` is `hsor`, `Priest_V1` is `hmpr`. When several units share a
  model the standard melee-map unit wins (`edot` over the morphed `edtm`, `ugho` over campaign `uigh`, `edoc` over `edcm`,
  `nmed` over `nmdm`, `hcth` over the campaign Death Knight `Ubru`, `Hart` / `Hjai` over the skin-only `Hpaa` / `Haja`).
- In game, autotest `hero_attack_data_matches_stock` creates every hero next to its stock unit and compares damage point,
  backswing, projectile art / speed / arc, weapon sound, walk / run speed and (since the cast point pass, Elfie and Bard
  added with cast fields only) cast point / backswing; it logs the stock unit's values as
  `FACT stock <id>` lines. First run (2026-12-03): every copied field equal on all 26 pairs, except The Captain's
  backswing reading 0.49 in game against 0.5 in the data (point + backswing would reach its 1.0 cooldown, so the engine trims it; the Defender, cooldown 2.2, keeps 0.5).
- What is copied, by kind:
  - melee hero, melee model unit: damage / backswing point, weapon sound `ucs1`, impact Z `uimz` / `uisz`, blend `uble`,
    walk / run `uwal` / `urun`;
  - ranged hero, ranged model unit: the above plus missile art `ua1m`, speed `ua1z`, arc `uma1`, launch X / Y / Z and
    swim Z (`ulpx` `ulpy` `ulpz` `ulsz`);
  - ranged hero whose model unit is melee (Warlock, Cursed): damage / backswing point, impact Z, blend, walk / run; the
    projectile (art, speed, arc, homing, launch point) stays as it was, the weapon sound stays none;
  - model unit without an attack (Elfie, Bard): blend, walk / run, impact Z only; attack data unchanged;
  - custom imported model (Soul Warden `war3mapImported\VillagerDruid.mdl`): nothing changed.
- Weapon type `ua1w` (melee `normal` / ranged `missile`) already matched on every hero, so it is not set. Attack type
  `ua1t` is a balance field and stays. Every hero carries an explicit `udp1` / `ubs1` (also where it equals the old
  value); World Editor will prune the ones equal to the base hero's default, `tests/hero_attack_data_test.py` reads
  them through the stock defaults.
- Projectile homing `umh1` stays on for every ranged hero (whether arrows can miss is gameplay, out of scope): the
  stock archers (`nhea`, `earc`) have it off, listed under "not applied" for Archer and Sniper.
- Cast point `ucpt` / backswing `ucbs` were left out of the first pass and applied after the owner's answer ("by the
  stock units", 2026-12-03): every hero with a stock source, the no-attack model units (Elfie, Bard) included, takes both
  from that unit; an empty stock cast point is 0. Ops `tools/objops/fix-cast-followups_w3u.json` (56 sets on 28 heroes,
  explicit also where equal); Soul Warden keeps the `Hpal` 0.5 / 1.67. The last column lists old → new.

## Table

Old values: the hero's own field, else its base hero's stock default (`Hpal` melee, `Hblm` / `Hjai` ranged). Only changed
fields are listed; `udp1` / `ubs1` not listed kept their value.

| Hero | Profession | Model | Stock source | Kind | Changed (old → new) | Cast point / backswing old → new (applied later the same day); homing |
|---|---|---|---|---|---|---|
| `H001` | Man (beginner) | Peasant.mdl | `hpea` Peasant | melee | `ucs1` MetalHeavyBash → MetalLightChop; `uwal` 250 → 150; `urun` 250 → 150 | 0.5 / 1.67 → 0.3 / 0.51 |
| `H004` | Orc (beginner) | Peon.mdl | `opeo` Peon | melee | `udp1` 0.433 → 0.5; `ubs1` 0.567 → 0.5; `ucs1` MetalHeavyBash → MetalLightChop; `uimz` 60 → 45; `uwal` 250 → 180; `urun` 250 → 180 | 0.5 / 1.67 → 0.3 / 0.51 |
| `H002` | Elf (beginner) | HighElfPeasant.mdl | `nhew` High Elf Worker (campaign) | melee | `udp1` 0.433 → 0.5; `ubs1` 0.567 → 0.5; `ucs1` MetalHeavyBash → MetalLightChop; `uimz` 60 → 45; `uwal` 250 → 200; `urun` 250 → 200 | 0.5 / 1.67 → 0.3 / 0.51 |
| `H00K` | Elfie (beginner) | ElfVillagerWoman.mdl | `nhef` High Elf Female (campaign villager) | model unit has no attack | `uwal` 250 → 200; `urun` 250 → 200 | 0.3 / 2.4 → 0 / 0.51 |
| `H00B` | Berserk | Grunt.mdl | `ogru` Grunt | melee | `udp1` 0.433 → 0.33; `ubs1` 0.567 → 0.64; `ucs1` MetalHeavyBash → MetalMediumChop; `uwal` 250 → 240; `urun` 250 → 240 | 0.5 / 1.67 → 0.3 / 0.51 |
| `H00F` | Shaman | Shaman.mdl | `oshm` Shaman | ranged | `udp1` 0.55 → 0.43; `ubs1` 0.85 → 0.74; `ua1z` 900 → 1200; `ulpx` 15 → 0; `ulpz` 66 → 60; `uwal` 250 → 275; `urun` 250 → 275 | 0.3 / 2.4 → 0.6 / 1.4 |
| `H00J` | Warlock | Acolyte.mdl | `uaco` Acolyte | ranged hero, melee model | `udp1` 0.55 → 0.4; `ubs1` 0.85 → 0.5; `uwal` 250 → 150; `urun` 250 → 150 | 0.3 / 2.4 → 0.3 / 0.51 |
| `H00E` | Enchantress | Sorceress_V1.mdl | `hsor` Sorceress | ranged | `udp1` 0.55 → 0.75; `ubs1` 0.85 → 0.78; `ua1m` FaerieDragonMissile.mdl → SorceressMissile.mdl; `uma1` 0.15 → 0; `ulpx` 15 → 0; `ulpz` 66 → 85; `uwal` 250 → 200; `urun` 250 → 200 | 0.3 / 2.4 → 0.45 / 1.08 |
| `H00A` | Knight | Militia.mdl | `hmil` Militia | melee | `udp1` 0.433 → 0.39; `ubs1` 0.567 → 0.44; `ucs1` MetalHeavyBash → MetalMediumSlice; `uwal` 250 → 150; `urun` 250 → 150 | 0.5 / 1.67 → 0.3 / 0.51 |
| `H00D` | Soul Warden | VillagerDruid.mdl | none | custom model | none | 0.5 / 1.67 kept (no stock unit) |
| `H00G` | Druid | DruidoftheTalon.mdl | `edot` Druid of the Talon | ranged | `udp1` 0.55 → 0.5; `ubs1` 0.85 → 0.67; `ua1m` SkeletalMageMissile.mdl → DruidoftheTalonMissile.mdl; `uma1` 0.25 → 0.15; `ulpx` 15 → 0; `ulpz` 66 → 60; `uwal` 250 → 180; `urun` 250 → 180 | 0.3 / 2.4 → 0.7 / 1.97 |
| `H00H` | Mage | Priest_V1.mdl | `hmpr` Priest | ranged | `udp1` 0.55 → 0.59; `ubs1` 0.85 → 0.58; `ua1m` SerpentWardMissile.mdl → PriestMissile.mdl; `uma1` 0.15 → 0; `ulpx` 15 → 0; `ulpz` 66 → 60; `uwal` 250 → 185; `urun` 250 → 185 | 0.3 / 2.4 → 0.5 / 0.67 |
| `H00I` | Archer | HighElfArcher.mdl | `nhea` High Elf Archer (campaign) | ranged | `udp1` 0.55 → 0.72; `ubs1` 0.85 → 0.28; `ua1m` MoonPriestessMissile.mdl → ArrowMissile.mdl; `ua1z` 900 → 1200; `ulpx` 15 → 11; `ulpy` 0 → 62; `ulpz` 66 → 71; `uwal` 250 → 200; `urun` 250 → 200 | 0.3 / 2.4 → 0.3 / 0.51; homing on (stock off, not applied) |
| `H00L` | Cursed | Demoness.mdl | `ndqn` Succubus | ranged hero, melee model | `udp1` 0.55 → 0.33; `ubs1` 0.85 → 0.64; `uwal` 250 → 200; `urun` 250 → 200 | 0.3 / 2.4 → 0.6 / 0.2 |
| `H00C` | Bard | Runner.mdl | `enec` Night Elf Runner (campaign) | model unit has no attack | `uwal` 250 → 200; `urun` 250 → 200 | 0.5 / 1.67 → 0 / 0.51 |
| `H00N` | Rider | WolfRider.mdl | `orai` Raider | melee | `udp1` 0.433 → 0.5; `ubs1` 0.567 → 0.5; `ucs1` MetalHeavyBash → MetalMediumSlice; `uwal` 250 → 360; `urun` 250 → 360 | 0.5 / 1.67 → 0.6 / 0.2 |
| `H00U` | Sorcerer | Medivh.mdl | `nmed` Medivh (campaign creep) | ranged | `udp1` 0.55 → 0.6; `ubs1` 0.85 → 0.49; `ua1m` FaerieDragonMissile.mdl → DruidoftheTalonMissile.mdl; `ulpx` 15 → 0; `ulpz` 66 → 60; `uwal` 250 → 200; `urun` 250 → 200 | 0.3 / 2.4 → 0.3 / 0.51 |
| `H00V` | Prophet | Jaina.mdl | `Hjai` Jaina (campaign hero) | ranged | `ubs1` 0.85 → 0.4; `ua1m` FaerieDragonMissile.mdl → FireBallMissile.mdl; `uwal` 250 → 400; `urun` 250 → 400 | 0.3 / 2.4 → 0.3 / 2.4 |
| `H00M` | Defender | TheCaptain.mdl | `hcth` The Captain (campaign) | melee | `udp1` 0.433 → 0.5; `ubs1` 0.567 → 0.5; `ucs1` MetalHeavyBash → MetalMediumSlice; `uwal` 250 → 200; `urun` 250 → 200 | 0.5 / 1.67 → 0 / 0.51 |
| `H000` | Fallen | Ghoul.mdl | `ugho` Ghoul | melee | `udp1` 0.433 → 0.39; `ubs1` 0.567 → 0.44; `ucs1` MetalHeavyBash → WoodMediumBash; `uwal` 250 → 220; `urun` 250 → 220 | 0.5 / 1.67 → 0 / 0.51 |
| `H00P` | Paladin | Arthas.mdl | `Hart` Arthas (campaign hero) | melee | `uwal` 250 → 200; `urun` 250 → 200 | 0.5 / 1.67 → 0.5 / 1.67 |
| `H003` | Overlord | Necromancer.mdl | `unec` Necromancer | ranged | `udp1` 0.55 → 0.53; `ubs1` 0.85 → 0.47; `ua1m` FaerieDragonMissile.mdl → NecromancerMissile.mdl; `uma1` 0.15 → 0; `ulpx` 15 → 0; `ulpz` 66 → 60; `uwal` 250 → 200; `urun` 250 → 200 | 0.3 / 2.4 → 0.5 / 0.5 |
| `H2W0` | Warcrafter | ChaosWarlock.mdl | `nchw` Chaos Warlock (campaign) | ranged | `udp1` 0.55 → 0.43; `ubs1` 0.85 → 0.74; `ua1m` FaerieDragonMissile.mdl → FireBallMissile.mdl; `ua1z` 900 → 1100; `uma1` 0.15 → 0; `ulpx` 15 → 0; `ulpz` 66 → 60 | 0.3 / 2.4 → 0.3 / 0.51 |
| `H00S` | The Seer | HeroFarSeer.mdl | `Ofar` Far Seer | ranged | `udp1` 0.55 → 0.3; `ubs1` 0.85 → 0.5; `ua1m` FaerieDragonMissile.mdl → FarseerMissile.mdl; `ua1z` 900 → 1200; `ulpx` 15 → 0; `ulpz` 66 → 60; `uwal` 250 → 260; `urun` 250 → 260 | 0.3 / 2.4 → 0.3 / 1.07 |
| `H00X` | Wrath | DruidoftheClaw.mdl | `edoc` Druid of the Claw | melee | `udp1` 0.433 → 0.33; `ubs1` 0.567 → 0.53; `ucs1` MetalHeavyBash → WoodHeavyBash; `uwal` 250 → 240; `urun` 250 → 240 | 0.5 / 1.67 → 0.5 / 1.17 |
| `H00T` | Keeper | Furion.mdl | `Efur` Furion Stormrage (campaign hero) | ranged | `udp1` 0.55 → 0.4; `ubs1` 0.85 → 0.77; `ua1m` FaerieDragonMissile.mdl → KeeperGroveMissile.mdl; `uma1` 0.15 → 0.1; `ulpx` 15 → 0; `ulpz` 66 → 60; `uwal` 250 → 180; `urun` 250 → 180 | 0.3 / 2.4 → 0.5 / 1.17 |
| `H00Q` | Herald | watcher.mdl | `nwat` Watcher (campaign) | melee | `udp1` 0.433 → 0.33; `ubs1` 0.567 → 0.64; `ucs1` MetalHeavyBash → MetalMediumChop; `uwal` 250 → 290; `urun` 250 → 290 | 0.5 / 1.67 → 0 / 0.51 |
| `H00W` | Sniper | Archer.mdl | `earc` Archer | ranged | `udp1` 0.55 → 0.72; `ubs1` 0.85 → 0.28; `ua1m` FaerieDragonMissile.mdl → ArrowMissile.mdl; `ulpx` 15 → 11; `ulpy` 0 → 62; `ulpz` 66 → 71; `uwal` 250 → 290; `urun` 250 → 290 | 0.3 / 2.4 → 0.3 / 0.51; homing on (stock off, not applied) |
| `H02L` | Damned | DemonessBlue.mdl | `ndqp` Maiden of Pain | ranged | `udp1` 0.55 → 0.33; `ubs1` 0.4 → 0.64; `ua1m` FireBallMissile.mdl → NecromancerMissile.mdl; `uma1` 0.15 → 0; `ulpx` 15 → 0; `ulpz` 66 → 60; `uwal` 400 → 200; `urun` 400 → 200 | 0.3 / 2.4 → 0.6 / 0.2 |

## Notes

- **Ranged hero, melee model** (projectile kept, only the swing timing copied): Warlock `H00J` (Acolyte `uaco`, melee),
  Cursed `H00L` (Succubus `ndqn`, melee; the ranged Maiden of Pain `ndqp` uses `DemonessBlue.mdl`, the Damned's model).
  Their launch point stays the Blood Mage's (15, 0, 66).
- **Model unit without an attack**: Elfie `H00K` (`nhef`, a campaign villager) and Bard `H00C` (`enec`, the campaign Night
  Elf Runner) keep the `Hblm` / `Hpal` attack timing; only the walk / run animation speed moved.
- **No melee hero has a ranged model unit**, and every other ranged hero's model unit is ranged.
- **Custom model**: Soul Warden `H00D` (`war3mapImported\VillagerDruid.mdl`): data kept. (`BloodelfMage.mdl` is imported
  too, used by `H012` and the mentor `h01K`, not by a profession hero.)
- **Keeper `H00T` (`units\nightelf\Furion\Furion.mdl`)**: the file exists in the game but no stock unit names it any more;
  the current data gives Furion Stormrage `Efur` the Reforged-era `MalFurion` model. `Efur` is the only unit whose skin
  entry is the `// furion` one (sound set `Furion`, icon `BTNFurion`), so its attack data was copied. Needs a look on
  screen: the legacy model's attack animation may not match `Efur`'s 0.4 damage point.
- **Archer / Sniper arrows stay homing** (review ruling: homing is gameplay, not presentation), although the stock
  archers' arrows are not. `hero_attack_data_in_game` checks that 4 of 4 Sniper arrows land on a target walking away.
- **Projectile art the owner had picked is replaced** by the stock unit's: Enchantress Faerie Dragon → Sorceress, Druid
  Skeletal Mage → Druid of the Talon, Mage Serpent Ward → Priest, Archer Moon Priestess → plain arrow, and every tier-2
  placeholder (Faerie Dragon / Jaina's fireball). Shaman already had the Far Seer missile, its stock art. Warlock (Avenger)
  and Cursed (Vengeance) keep theirs.
- **Selection scale `ussc`, listed, not changed** (most heroes have 1.0, the owner also set model scales): Rider 1.0 vs
  Raider 1.6 (model scaled 1.3), The Seer 1.0 vs Far Seer 2.0, Wrath 1.0 vs Druid of the Claw 2.0, Prophet 1.0 vs Jaina
  1.5. The tier-2 heroes also keep the base hero's shadow size.
- **Cast point** (applied): the `Hblm` / `Hjai` copies cast at 0.3 s with a 2.4 s backswing, the `Hpal` copies at
  0.5 / 1.67. Largest changes: slower to cast, Druid 0.3 → 0.7 (Storm Magic now 0.7 + 1.5 s from the order), Shaman,
  Cursed and Damned 0.3 → 0.6, Mage, Overlord and Keeper 0.3 → 0.5, Enchantress 0.3 → 0.45, Rider 0.5 → 0.6; faster,
  Defender, Fallen, Herald and Bard 0.5 → 0 (skills go off at the order), Elfie 0.3 → 0, Man, Orc, Elf, Berserk and Knight
  0.5 → 0.3. Cast point unchanged: Warlock, Archer, Sorcerer, Warcrafter, The Seer, Sniper (0.3), Prophet (0.3 / 2.4), Paladin
  (0.5 / 1.67), Wrath (0.5). Every backswing but Prophet's and Paladin's got shorter (Cursed, Damned, Rider 0.2). The cast
  point adds to every skill's felt time, a cast-time skill's bar starts after it (`Cast` starts at the effect event, no
  code assumes a cast point value); the backswing only delays the next order when the player does not issue one.
- Code: no script reads a hero's damage point or projectile speed; Ambush / Backstab wait at most 3 s from the attack
  start to the hit, far above the longest new swing + flight (Enchantress 0.75 s + 600 / 900 s).
