# Known bugs and debt

Found while documenting the code after the Lua conversion. Most are inherited from the original YDWE map; "Lua" marks problems that only exist or got worse in Lua mode. Details and more findings: the "Suspicious code" section of each `systems/*.md`.

## Open
- Drops and Enhancement Stones (2026-12-09, branch `feat/drops-stones`, `systems/game_systems.md` "Drops", "Craft",
  "Elixirs"): boss uniques x0.8, creep recipes 2.5 %, creep `resources` and `elixirs` groups, stone tiers `I5E2` / `I5E3`
  (save 208-209). ~~Not run in game~~ (merged 2026-12-10, G11a game-lane run: every listed autotest green, plus the
  save/load round trips; a created stone has 1 charge, stones stack to 5; capture `stones_screenshot`,
  `~/Downloads/claude/restoria/screens/stones_ground_inventory{,_crop}.png`). Open:
  - Needs the owner's eyes (capture above): both stock icons exist (CASC `BTNManaStone.dds`, `BTNSoulGem.dds`) and draw:
    green shard / blue mana stone / purple soul gem; the Superior stone's icon is purple while its name is orange `ff8000`
    (legendary colour borrowed, not equipment); on the ground the 255/150/40 tint makes the Superior shard brown-orange,
    the Greater one is clearly blue.
  - Boss kinds per kill: Askara, Cronk, Balar and Grif reach a mean of 7.4-7.6 (7.7-7.8 before the 0-3 stones of
    2026-12-10; cap in `tests/drops_test.lua` raised from 7 to 8) because the stone is one more `always` entry; the owner may prefer the stone in the `materials` group.
  - The four stock Draenei of the Bandit Camps (`ndrd`, `ndrf`, `ndrs`, `ndrw`) have no drop row, so no elixirs.
  - `war3map.wts` comment lines above `I020`'s strings still say "Reinforcement Stone" until the next World Editor save
    rewrites them (only comments; the texts are new).
  - Stone supply: `I5E2` / `I5E3` come only from bosses (0-3 per kill for 3 participants since 2026-12-10, 1.5 on
    average), no shop; the Middlestone
    quest keeps paying `I020`.
- Boss uniques (2026-12-08, merged 948ebfc, `design/boss_uniques.md` "As built"): one unique per boss, the
  four new ones `I598` `I599` `I59A` `I59B`, Sting of Amatista `I02P` taken over, the Sabre's Duel, stat fixes on the old
  ones. ~~Not run in game~~ (G9 run 2026-12-08: every `bu_*` and changed test green, the engine assumptions confirmed in
  `systems/libs.md` "Boss uniques", six tooltips and five effects captured). Open after it:
  - ~~Parry on normal items: the owner's rule (shields and chests only) binds uniques now; normal heads `I039` `I590`
    `I500`, belts `I03P` `I512` and weapons `I501` `I502` still carry Parry~~ (item refactor 2: Parry only on shields
    and chests, one `NEW_STAT_SLOTS` table).
  - ~~Five normal items below level 25 carry a unique's S2 classic pair (`I012`, `I014`, `I01L`, `I02A`, `I02C`)~~ (item
    refactor 2: none left, the slot rule R6 holds from level 5).
  - `A046` (-75 Health, the old Sting line) is on no item now (kept in the map).
  - Needs the owner's eyes: ~~the five new tooltips by a hover, the Duel / Roar / Web / Step effects on screen~~
    (captured, `~/Downloads/claude/restoria/screens/unique_*_crop.png`); whether an 8 s roar taunt and a re-issued duel
    taunt feel right on real packs; the target cursor of the Web and the Step by his own click (only the Duel was clicked
    for real); ~~heal numbers of a pack crowd the hero~~ (G9b, 7c365fd: Roar prints one summed number per second, retaken
    `unique_roar`: one `+1005` under the health bar); the pack's own damage numbers still gather over the footmen.
  - The Step has no area cursor (`A3U6` Ncl3 1, no targeting image); add bit 2 if the owner wants one.
- Item refactor (2026-12-08, merged 53a6f2c, `design/item_refactor.md`): 54 items and two set tiers carry the
  new stat lines; ~~not run in game~~ (2026-12-08 G8 game-lane run: every changed item gives its catalogue line, `A3R0` /
  `A3R1` / `A3R2` work, save / load keeps them, set tiers green, tooltips of `I03B` and `I501` read right on screen;
  `systems/libs.md` "Item refactor and Block"). Needs the owner's eyes: the other 52 tooltips by a real hover (only two
  captured), the two changed set buff texts on the buff bar (checked as data only). Follow-ups of the
  design's open questions:
  - Level 55 item batch: a hybrid pair for Paladin and Fallen (a ring with Critical Chance + Spell Critical Chance + Armor,
    a one-hand Strength weapon with Parry; hybrids lose 8-10 % at 55) and caster gloves (Intelligence, Casting Speed, Mana
    Regeneration; Casting Speed stops at 24 % without them), plus a caster weapon and a physical neck.
  - ~~Levels 5-15 budget pass~~ (item refactor 2: every item from level 5 in its window, no hidden negatives): the over-budget items stay best in slot up to 55 (Gladiator's Belt `I014` 195 VP at level 15,
    ~~Sting of Amatista `I02P`~~ (a boss unique since 2026-12-08), Heart of Wolfern `I02A`, Special Ring `I00L`, Apprentice
    Shirt `I00B`, Scout's Staff `I02G`, Unusual Orb `I000`; ~~hidden -75 HP `A046` on `I02P`~~, -2 INT `A00O` on `I00L`,
    -5 % Attack Speed `A01U` on `I006`); start with `I014`.
  - Playtest watch: the Berserk at 55 crits 42 % of swings for x3.05 (fallback Rage Strike `critDamage` 0.20 per rank);
    tanks trade 6-10 % Health for 20-26 % avoidance (if they feel brittle on Grif, a tank neck with Health and Armor only).
- Item refactor 2 (2026-12-08, branch `feat/item-refactor-2`, `design/item_refactor_2.md` section 8): signature items
  (30 of 95), 58 new lines, regeneration real (Health 12-20 HP/s on signature items, Mana Regeneration in percent at 0.4 VP
  per %), Parry on shields and chests only, levels 5-20 at budget, bonus abilities `A3V0`-`A3VG`, Gravewatch Bulwark 3 and
  Mourning Weave 3 tiers, the stat panel counts `AIs2` attack speed. ~~Not run in game~~ (merged 4eb8fc8, G9b run
  2026-12-08: the `ir_*` / `ir2_*` tests and the changed item tables green, every engine assumption confirmed in
  `systems/libs.md` "Item refactor 2"; captures `items2_*`). Open:
  - Noaru's Singing Orb `I59B` shows `+100% Mana Regeneration` and is 158 VP at the new price, over its unique window
    117-143 (`item_style.UNIQUE_REPRICE`); the uniques design should re-price it (e.g. +60 %, 142 VP) and drop the allowance.
  - Wooden Bow `I00I` (level 5, unchanged): the tooltip says +3 Agility, its `A00C` gives +5 (35 VP, window 27-33 by the
    ability); give it `A00B` (+3) or change the tooltip. The lint compares ability stat names only.
  - ~~Rookie Gloves `I00F`: name and band say level 5, `ihtp` (required level) is 1.~~ (2026-12-10, `feat/equipment-slots`: life 5)
  - ~~`game_systems.md` "Combat stats" > Sources still names "Gravewatch Bulwark 3 `parry` 0.05"~~ (corrected at the merge).
  - Vault: run `tools/vault_export.py` in the main checkout (items get `tag`), one `6 Changelog.md` line; the owner's
    eyes on a real hover of the other new tooltips (captured by script: `I513`, `I512`, `I03R`, `I58C`, `I00L` and the
    Gravewatch Bulwark / Mourning Weave set buffs, `~/Downloads/claude/restoria/screens/items2_*_crop.png`, all readable).
  - Hybrids at 55 are +13 / +15 % (design section 5); fallback if they feel too sturdy: Bulwark Girdle 16 HP/s, Mourner's
    Shroud 15 HP/s.
- Stat panel (2026-12-08, merged fe34cd5, `systems/game_systems.md` "Stat panel"): ~~not run in game~~ (2026-12-08
  game-lane run: every `stat_panel_*` green, 18/18 with the touched neighbours, no Lua errors). ~~`StatPanelPanel.LAYOUT` is
  a guess~~ (tuned from captures, b8f888f: panel x 0.012-0.356, y 0.435-0.21; button 0.022 at (0.567, 0.157) above the
  inventory title). ~~The `FACT` lines: HP/s, MP/s (the `AIrm` percent on the INT part is assumed) and the attack
  interval~~ (all equal the measurement, damage reduction too; `systems/libs.md` "Stat panel"). Open:
  - Not in the numbers: regeneration and attack speed from buffs and auras (fountain, Rejuvenation, Bloodlust,
    Endurance Aura, slows), regeneration type, the hero defense type's 0.90 and the difficulty factor in Damage
    Reduction. ~~The Soul Warden's wolf-mode dodge (`SoulWarden`, its own roll) is not in Dodge~~ (merged 3fd660f: the
    wolf's dodge is a `dodge` source, Block a stat; run in game 2026-12-08, Block row "25.0 % (N)" on screen).
  - Needs the owner: a real mouse click on the stats button and the close icon, 16:9 (captures were a wide window with
    the 4:3 UI centred) with the expanded multiboard, multiplayer (each player sees only his own panel), and whether
    the plate swallows right-clicks on the world under it (as for the boss meter).
  - Test-only engine crash: a second fake paint of the player board in one game crashes the game (`systems/libs.md`
    "Stat panel"); not reachable by the real board, which keeps its row count.
- Boss loot slots (2026-12-07, merged 655b3a6, `design/boss_loot.md`): ~~not run in game~~ (2026-12-07 game-lane run:
  every `boss_drops_*`, `<boss>_respawn_drops_loot`, `bs_cospar_drop_row`, `dw_grif_loot_row`,
  `chain_trophy_drops_when_idle` pass). ~~Gold Coin `I029` assumed to come without charges~~ (it comes with 1, so four coins
  were one coin worth one pickup; fixed 498432f, powerups are made one per count). Capture `boss_loot_announce`: one line
  per kind with counts. Open: the boss name in the announce keeps its legacy colour (Wolfern's dark grey `5B5B5E` is hard to
  read on grass; owner's call). Gaps of the design (section 3), new items needed:
  - ~~G1, the next items task (owner): Cospar's Gilded Sabre, a level 35 unique for a 12 % `unique` group on Cospar~~
    (2026-12-07, branch `feat/cospar-sabre`: `I597`, see the Sabre entry below).
  - G2, after a playtest: a recipe for a level 25 piece in Noaru's recipe slot (today his slot holds level 20 recipes).
  - G3, after a playtest: optional uniques for Amatista (level 20) and Noaru (level 27), about 10 %.
- Cospar's Gilded Sabre `I597` (2026-12-07, branch `feat/cospar-sabre`, `systems/game_systems.md` "Equipment"): ~~not run in
  game~~ (2026-12-07 G5 run, merged f352517: `bs_cospar_drop_row`, `bs_cospar_sabre_{stats,unique,drop,save_load}` pass, the
  code keeps it as 203). ~~No attack-miss rate measured~~: Parry works on a hero, 10.5-11.8 % of 600 swings missed
  (`bs_cospar_sabre_evasion`, `systems/libs.md`). ~~Needs eyes: icon and tooltip~~: capture
  `~/Downloads/claude/restoria/screens/cospar_sabre{,_crop}.png` shows the icon, the orange name and every tooltip line. Open:
  - ~~Evasion sources are assumed not to add up (the highest counts), so Parry adds nothing to a hero whose own evasion is
    10 % or more; not measured.~~ (2026-12-08: the Sabre parries by the `parry` stat, `A59L` deleted; 60 of 600 swings,
    0.100; stat sources add up under the 50 % dodge + parry cap.)
  - The +3 % attack speed (`A060`) is pinned by its `Isx1` field only; `BlzGetUnitAttackCooldown` returns the base
    cooldown (2.2 before and after), so the attack rate itself is not measured.
- XP text (2026-12-07, branch `fix/drops-exp-text`): ~~not seen in game~~ (2026-12-07: `exp_kill_one_text` shows one scripted
  grant and one `+N Exp` tag per kill, no engine kill XP on top; a reward over three levels fires one level event and one
  level-up effect). Needs the owner's eyes and ears: the `+N Exp` text on screen once per kill and per quest reward, the
  level-up flash, and whether the level-up **sound** still plays with eye candy off.
- Wrath and mentors (2026-12-07, branch `fix/wrath-mentors`): ~~unverified in game~~ (2026-12-07):
  - ~~Wrath move speed at the minimum after Spirit Leap~~: confirmed fixed, the speed after leaps and slows equals the
    speed before in all four modes (`systems/libs.md`, `GetUnitMoveSpeed` row).
  - ~~Whether `IsTerrainPathable` sees closed gates and pathing blockers~~: it sees neither; `Dash` now probes with an item
    (7d8d3cd), Spirit Leap stops short of all three closed gates and the tried blockers. Open: `BossGeo.reach` (boss leap
    and charge paths) and Cronk's leap still use `IsTerrainPathable`, so a boss may cross a closed gate or a blocker;
    switch them to `Dash.walkable` if that shows in play.
  - ~~Tier-2 mentors sell nothing~~: confirmed (`tier2_mentors_placed_without_books`); a mentor still selects.
- Unit mana (2026-12-07, branch `fix/unit-mana`, `systems/game_systems.md` "Unit mana"): ~~not run in game~~ (2026-12-07: the
  four `unit_mana_*` tests and `boss_no_mana` pass; created and respawned units start full, kill XP keeps the hero's mana).
  Open:
  - Needs eyes: max mana 0 hides the mana bar of the unit.
  - Creeps that start full can cast more at once: `ndrs`, `ndrd`, `ndrh`, `ndrm`, `uban`, `uswb`, `n5C5` started with
    a quarter to a half of their pool; `n006` (no regeneration) has 40 more for its whole life.
- Pet and bandit quests (2026-12-07): pet pickup by the pet's own level, "Teleporting" on the buff bar, bandit quest
  chances, n/m lines and repeatables pass in game. Fixed on the way: a collect pickup merged into a stack printed no
  count line (13425b8). Needs the owner's hand: a real right-click pickup with a full pet bag; the F9 quest log line
  (`QuestItemSetDescription`) on screen.
- Buff bar (2026-12-04, merged 6d3d159, test build b012, `systems/game_systems.md` "Buff bar"): run in game on macOS,
  `buff_bar_*` 12/12, templated frames live (toc loads), captures `~/Downloads/claude/restoria/screens/buff_bar{,_debuff_tip}{,_crop}.png`.
  Fixed after the captures: tooltip drawn under later icons (7878238), stock buffs titled by their rawcode (3e02225).
  Engine facts in `systems/libs.md` "Buff bar". Open:
  - Needs the owner's hand and eyes: a real hover shows the tooltip (a script cannot hover), the flicker in motion, 16:9
    and the expanded multiboard, a full row of 12 icons next to the day/night clock, a long tooltip over the zone title.
  - The tooltip's separator line under the title is not drawn (the fdf's `ToolTipHorizontalSeparator`); cosmetic.
  - Stock buffs show the name of an ability that applies them, in the client's language (Russian on a ruRU client), and
    no description; custom buffs are English. Item ability durations and area casts are not covered by a test.
  - Scripted effects without a player-facing name and icon stay invisible until their owner passes `show` (or calls
    `BuffBar.show` / `hide`): the Fallen's souls (`SkillMarks` `SOULS` on the Fallen), the Herald's Rally (`RALLIED` on
    allies), the Warcrafter's drums mark (`DRUMS`; its native `B8W1` shows), Grove Ring Barkskin (`UnitDeltas.timed`
    armor in `unique_items.lua`), the Deadly Way bile slow (`UnitDeltas.set` move speed on the hero), Askara's Soul Link
    (no helper owns it), `Cast.grantInstant` (no production caller). Owner to give names, texts and icons.
  - Custom buffs with placeholder names would show them if they ever land on a hero: `B00R` and `B01B` "123"; buffs
    without a name of their own (`BNab`, `BUav`, `Bbsk`, `Bfro`, stock ones) show the name of an ability that applies them.
  - Timers are estimates (coordinator ruling 2026-12-04, kept as is): the time counts from the poll that saw the buff,
    so it can read short by a missile's flight; a unit-target cast that did not land still restarts the target's
    timer; an area cast restarts timers within its area + 200; a buff from a missile slower than 2 s gets no time;
    with more than 12 entries in a row the oldest are not shown. Side guesses (`python3 tools/gen_buffs.py report`) were reviewed once; wrong ones go in `HARMFUL_OVERRIDES`.
  - Cost: 224 buff checks per hero every 0.25 s (about 6300 `GetUnitAbilityLevel` calls per second with 7 heroes).
- Buff sides (2026-12-07, branch `fix/buff-sides`, `systems/libs.md` "Buff sides"): ~~not run in game~~ (2026-12-07: a hero in
  Amatista's cloud carries `B3M0`, shown as the debuff "Toxic Cloud"; the stock status row shows nothing for it, so no
  rebuild; Noaru's Starfall lands `AEsd`, shown as the debuff "Starfall"; the stock status row does not show `AEsd` at
  all). ~~Open: a `Bprg` (Purge) on the hero during the Noaru Starfall test sits in the buff row (registry side guess "not
  harmful"); who applied it is not traced~~ (2026-12-10, `fix/small-fixes-4`: Sowuh `n006`, the first add of Noaru's
  ultimate wave, casts the creep Purge `ACpu`; `Bprg` is a debuff by `HARMFUL_OVERRIDES`; autotest
  `buff_bar_enemy_purge_debuff`, passes in game G13 2026-12-10). Left: the Bard's ally dispel `A00S` (`AIlp` base) links `Bprg`
  too; if the engine leaves `Bprg` on the ally, the bar shows it as a debuff (the bar has no per-caster side).
  Bar times of 3600 s or more are dropped (`HELD`).
- Player board (2026-12-07, branch `feat/board`, `systems/quests_and_world.md` "Player board"): ~~not run in game~~
  (2026-12-07: `board_*` pass; the `board` capture shows every column readable, icons drawn, no empty square, no overlap
  with the boss meter or the buff bar; padding widened, be0dd34). Open:
  - Needs the owner's eyes: 16:9 and the expanded board in multiplayer with real names and heroes.
  - ~~GS counts every item in the six slots by its life: elixirs, trophies, keys, recipes and resources +1, skill books +15..60,
    the stock-life artifacts (`I005`, `I00E`, Magia, shards: life 75) +75. Owner to decide whether GS should count equipment only.~~
    (2026-12-08, branch `feat/gs-on-vp`: GS = the sum of the equipment Value Points from `src/generated/item_values.lua`,
    anything else 0; G10 2026-12-08: `board_*` green, the `board` capture shows four-digit GS (1242, 1049, 1071) inside
    the column.)
  - ~~Pickup level gate (item life) differs from the level in the name: Rookie Gloves (5th level) `I00F` life 1, Amulet of Noaru
    (20th level) `I013` life 15, `I02G` (15th level) life 10~~ (2026-12-10, `feat/equipment-slots`: life = the level in the
    name for every item but recipes, `item_style.py` lint `level_lint`; Taro (12) still drops the Scout's Staff, now level 15,
    exempt in `test_no_boss_entry_above_the_boss_level` until the owner decides).
  - Items without a level in the name keep a life that looks like a stock leftover: `I005` Stone of Life, `I00E` Talisman of
    the Forest, Magia `I00M` / `I00R` / `I00T`, shards `I00N`-`I00Q` (life 75, so a hero below 75 cannot pick them up),
    ~~the profession books `I001`-`I004`, `I00S`, `I00U`-`I00Z` (life 5, their tooltip says "Required: 10 Level")~~
    (2026-12-10, `feat/autosave-toggle`: life 10, `item_style.py` lint reads the tooltip's "Required: N Level";
    `profession_book_level` passes in game, G14 2026-12-10; Vulfern (level 5) still drops `I001` / `I002` / `I00Y`, which only the
    pet of a hero level 5-9 can carry: owner to confirm), `I02E` Spider Venom (life 10). Owner to decide each.
  - ~~Party re-shows the player board every 3 s (seven times per tick), which probably hides the vote kick board within 3 s of
    its start~~ (2026-12-10, `fix/small-fixes-4`: the vote board covers the player board until the vote ends; autotest
    `vote_kick_board_stays_up`, passes in game G13 2026-12-10).
- Multiplayer (owner): none of the 2026-12-07 changes ran with a second player: board per player, boss loot participants
  from real players, buff bar and arrows visible only to their owner, hold to move.
- Frozen Fields teleport (2026-12-03, branch `feat/tp-frozen-fields`): button "Frozen Fields (40th level)" in the Icy
  Hills dialog to the owner's `TP_frozen_fields`, and a provisional `frozen_fields` zone title box (-17664, -20320)..
  (-10336, -14500) carved out of Frozen Valley (the L40-42 creep tier). Owner to confirm the name, the level label and
  the box. A hero who dies there revives in the first village (`HeroSpawn1stVillage`), as anywhere in Frozen Valley.
  ~~`ff_teleport_button` not yet run in game~~ (2026-12-03: passes in game).
- Hero cast point / backswing from the model's stock unit and Thermal Shock chill mark 4.5 s (2026-12-03, branch
  `fix/cast-followups`, `design/hero_attack_data.md`, `design/cast_time.md` 5.2). ~~Not yet run in game~~ (2026-12-03:
  `hero_attack_data_*`, the Thermal Shock tests and every `cast_*` test pass; four tests pinned to the old cast timing
  were fixed: Warlock, Stream of Light, Insect Swarm, Requiem). Whether the engine trims a cast backswing like it trims
  The Captain's attack backswing is still unknown. With the Warlock's backswing 0.51 (was 2.4) the hero auto-attacks
  right after Darkness Magic. Needs eyes on screen: heroes with cast point 0 (Defender, Fallen, Herald, Bard,
  Elfie) may skip the spell animation's wind-up; Druid Storm Magic now 0.7 s before the bar; the backswing 0.2 s
  (Cursed, Damned, Rider) may cut the spell animation short. Vault tooltip of Flamestrike changed (`vault_export.py`).
- Bandit sets (2026-12-03, branch `feat/bandit-sets`, `systems/game_systems.md` "Item sets"): Roadwarden, Exile's and
  Highwayman's sets, the crafted pieces `I590`-`I592`, recipes `I593`-`I595` and Cospar's Seal `I596`. ~~Autotests
  `bs_*` not yet run in game~~ (2026-12-03: all pass). Open:
  - ~~Engine assumption: item move speed bonuses (`AIms`) do not add up~~ (2026-12-03, measured: the highest counts,
    removing `A598` drops the speed by exactly 3). With another move speed item above +5 (no Neck or other slot has one
    today) the +3 would vanish.
  - A set's tooltip buff is not shown while the hero is invulnerable (self-only aura; `systems/libs.md`).
  - Attack speed of the Highwayman's 3-piece `A597` is checked by its `Isx1` field on the hero, not by a measured
    attack rate.
  - Needs eyes on screen: icons of the new items (`BTNInv_helmet_15`, `BTNINV_Jewelry_Talisman_01`, `BTNInv_boots_03`,
    stock `BTNMedalionOfCourage` for the seal) and the set tooltip buffs (icons of the Bulwark, Prayer Orb, Dirk).
  - Vault notes not regenerated (`tools/vault_export.py`); the drafts' Black Powder ingredient and the vendor Outfitter
    Bram are not built (owner ruling).
- Placed units generated from `war3mapUnits.doo` (2026-12-03, branch `feat/we-sync`, `tools.md` "World Editor round
  trip"). Where the old hand-patched `units.lua` and the World Editor data disagreed, the data won; not run in game yet:
  - ~~Owner to confirm: drop `START_MANA_ZERO_TYPES` in `tools/gen_placed.py`~~ (owner 2026-12-07: dropped, and the
    generator no longer writes the doo's start mana; every placed unit starts with its type's initial mana, "Unit mana"
    above).
  - Colours follow the unit types' team colour: `H023` now 8 (was 12), the Frozen Valley vendor `n01B` 9 (was 0),
    `H000`, `H02K`, `H02L`, `H2W0`, `U005`, `n00V` at (-7808, 0), `n5B0`, `n5Q0` get an explicit 8.
  - `CronkHome` / `BalarHome` on World Editor's 32 grid (16 units from the old rects): boss home and respawn spot.
  - Units are created in `war3mapUnits.doo` order (handle ids differ; code that needs one unit finds it by type and
    expects one). ~~Check in game: `boot`, `deadly_way_world`, the boss and mentor tests~~ (2026-12-03: full suite, no
    failure traced to creation order, handle names, starting mana or the moved rects).
  - No `war3map.lua` written by World Editor 2.0 was at hand (the owner's saves are on his PC): the output format
    follows the original map's `war3map.j` and the committed file. On the next owner save, compare its own
    `CreateAllUnits` / `CreateRegions` with ours (extract it next to `map/`, diff the two functions), and check that it writes no `SetUnitScale` for a unit scaled in the editor (the generator only warns on per-unit scale).
- Cast time for the tier-1 and beginner casters (2026-12-03, branch `feat/cast-t1`, `systems/heroes.md` "Profession
  skill formulas"): ten skills rebased onto `ANcl`, stock effects back through dummy copies A3E1-A3E5 and script art.
  Merged into `main` with `feat/cast-t2` (be05471); full in-game suite 594/594, no Lua errors (2026-12-03, macOS).
  Needs eyes on screen:
  - Dummy missiles (Nature Strike, Magic of Darkness, Ice Magic, Fire Magic) leave the `h01T` dummy at the caster's
    position (no model, so no launch point), not the hero's hand.
  - The hold animation: the Channel copy plays the old `aani` (`attack` for Lightning Strike, `attack,2,...` for
    Nature Strike, `spell,throw` for the heals, `spell` for the rest); whether the hero holds a pose for 1-2 s.
  - Stock cast sounds of the hero's own Holy Light, Healing Wave, Chain Lightning and Storm Bolt are gone (Channel has
    none); the dummy casts keep theirs.
  - Fire Magic `A01M` read a native casting time of 3.0 s in game before the rebase (`AEsh` default; the object had no
    `acas`), so it may have cast 3 s natively; it is 2.0 s on the bar now.
  - Nature Strike tooltip says "1,2 x STAT" at level 2 (typo kept); its cooldown text said 10 s for an 8 s cooldown
    (fixed to 8).
- ~~Merged into `main` on 2026-12-02 without a game run~~ (full in-game suite on macOS 2026-12-02: 509/513 on the first run, no Lua errors; three test faults and one library gap fixed, see `handoff.md`). Not reproducible by script: a player's right-click on an item when the pet's six slots are full (scripted `smart` is rejected by the engine; `FullInventory` and its test use `getitem`); check by hand that a full pet still walks to a clicked item and stores it.
- Boss lines and AoE circles (2026-12-02, branch `fix/bosses`, merged): checked on screen by screen capture 2026-12-02: ~~whether the image circles render~~ (type 4 rendered nothing; now type 2 drawn 1.22 x the radius, the red ring passes through units at the radius), ~~whether intro lines show~~ (Taro's intro shows above-right of the boss), ~~Cronk's facing while paused~~ (`BlzSetUnitFacingEx` turns paused units). ~~Grif's line at height 360 not seen~~ (2026-12-03: it was off screen; every line now starts just above the boss's health bar, centred). ~~With mana costs gone the creep AI casts stock boss spells on cooldown (Bloodlust, Inner Fire, Chain Lightning, Howl of Terror, Mana Burn)~~ (2026-12-03, branch `fix/boss-cooldowns`: boss-only copies `A3K0`..`A3K8` and Vulfern's `A02P` got cooldowns near the old mana-limited cadence, `systems/bosses.md` "Stock spell cooldowns"). ~~Open: the autotests `boss_spell_cooldowns` and `boss_bloodlust_no_recast` have not run in game yet~~ (2026-12-03: both pass; Taro casts `A3K0` on order, 15 s cooldown, no mana). Still assumed, not shown by the tests: the creep AI casts a new-rawcode copy of a stock creep spell by itself like the original, and the preplaced Taro's `bloodluston` order turns on `A3K0`'s autocast (watch a fight); feel of the new cadence in play; Vulfern's `A02S` Big wolf has cooldown 0 (unchanged, mana never limited it): whether the AI recasts it non-stop is unchecked.
- Profession stat template (2026-12-02, branch `feat/t2-stats`, merged 2026-12-03; superseded 2026-12-09 by the per-class
  stat lines below, so its balance notes describe the old numbers):
  the four `hero_stats_*` autotests and the changed `tier2_soul_warden_*` pass in game (macOS, full suite 516/518, the
  two failures were tests pinned to the old stats, fixed). Engine facts confirmed (`systems/libs.md`): stats truncate
  (base + gain x (L - 1)), max HP = 1 + 15 x STR with `uhpm` 1, max mana = 5 x INT (+ `umpm` 60 for the Wrath only), an
  item's bonus crosses the tier-2 swap once. Open:
  - Balance in play: tier-2 naked primary at 40 is 79 (was 50 for the casters, 31 for the Wrath), so tier-2 skill damage
    and heals rise about 20-35 % at 40 (`design/tier2_skills.md` assumed 120 with gear; the bench numbers predate this).
    Archer AGI at 40 60 (was 39), mana 140 (was 260). Bard HP at 40 -135, Shaman -60.
  - Herald mana: 160 at 40, 190 at 50; Ambush 60 + Rallying Verse 70 + Final Crescendo 120 = 250 does not fit at 50.
    If he runs dry in play, raise his `umpm` (Wrath precedent: 60), not INT.
  - Damned `H02L` still has stock Jaina attack balance (cooldown, damage, range; its swing and missile now come from the
    Maiden of Pain, see "Hero attack data" below); Rider `H00N` has no `ua1t`/`ua1s`/`ua1d` (stock Paladin attack).
  - Next World Editor save prunes Archer `uagp` 1.0 and Wrath `upra` STR (equal to the stock base); harmless, the test
    reads stock defaults.
- Hero stat identity (2026-12-09, branch `feat/hero-stat-identity`, `design/hero_stats_rebalance.md`, `systems/heroes.md`
  "Hero stats"): every class has its own stat line inside one budget. ~~Not run in game yet~~ (merged 2026-12-10, G11a:
  the nine hero stat autotests green). Open:
  - ~~Engine facts the autotests assume, not seen in game~~ (all held in game on 29 heroes at two levels each: naked
    `BlzGetUnitArmor` = `udef`, no AGI armour; `GetUnitDefaultMoveSpeed` = `umvs`; max mana = `umpm` + 5 x INT).
  - Full suite once: casting tests at a fixed level that fill mana to the hero's max now see other pools (Berserk 75 at
    40, Knight 60 at level 1, Warlock 425 at 40); a test that casts more than the pool holds needs its mana set.
  - Balance in play (owner, one session): Berserk at 25 (attack speed felt), Knight / Defender against a Frozen Valley pack
    (tank time-to-die, `balance.lua` logs before / after), Mage vs Enchantress at 40, Rider speed 280, Wrath's Wolf mode
    with one AGI item (needs +19 AGI at 40, was +31). Elf's Nature Strike loses about 8 % (attribute sum 39 → 36 at 5).
  - Vault: a Changelog line (every class's stats change) was not written from the worktree.
- Hero attack data (2026-12-03, branch `feat/hero-attack-data`, `design/hero_attack_data.md`): every profession hero
  takes damage / backswing point, projectile, weapon sound and walk / run speed from its model's stock unit; checked in
  game against the stock units (`hero_attack_data_*`); merged into `main` 2026-12-03 (ae8a2c6), full in-game suite
  596/596 with the cast-time work. Open:
  - Owner's call: cast points (listed in the table, not applied) and selection scales (Rider, The Seer, Wrath, Prophet).
  - On screen: Keeper `H00T` uses the legacy `Furion.mdl`, which no stock unit names now; `Efur`'s data was copied.
    Warlock / Cursed launch their projectile from a melee swing (Acolyte, Succubus) at the Blood Mage's launch point.
  - The owner's hand-picked missiles (Faerie Dragon, Serpent Ward, Skeletal Mage, Moon Priestess) were replaced by the
    stock ones; Warlock and Cursed keep theirs.
  - ~~`dw_unique_splinter` fails on `ac99e7b` too~~ (2026-12-03, dbb892d: a test fault, see "Open bugs").
Every bug from the first pass is fixed (see below). The "Suspicious code" sections of `systems/*.md` were written before these fixes and also list minor leaks (locations, effects, groups) and smells that are still open; check them against the code before acting.

- Quest chains and zone gates (2026-12-02, branch `feat/quest-chains`, `systems/quests_and_world.md` "Quest chains,
  trophies and zone gates"): plain-tested; the five `chain_*` autotests and the updated `frozen_valley_quest_*`,
  `dw_quest_*`, `dw_teleport_round_trip` pass in game (2026-12-02, macOS; `chain_givers_renamed` added). Open:
  - **Every gate has a way round on foot** (pathing map `war3map.wpm` plus the placed trees and pathing blockers, trees
    and `YTpc` 128 x 128, `YTpb` 64 x 64, a hero needing 2 x 2 cells, each gate blocked as a 640-wide disc; gate
    footprints are not known, so this is an estimate). Routes found with all three gates shut: Middlestone -> Cospar via
    (-5520, -3472), (-8368, -3280), (-9904, -1936), (-12592, -1744), (-14704, -976), (-13520, -3184), north of `LTg3`
    through `gg_rct_DeadlyWaySouth` and along the top of the camps; Cospar -> Icy Hills via (-14544, -5168),
    (-16784, -7248), (-19344, -7568), (-19664, -8688), west of `ITg2`; Middlestone -> Deadway Camp via (-5520, -3472),
    (-8368, -3280), (-9168, -2640), (-9168, -1200), (-8336, -592), south and west of `DTg3`. Until the owner closes these
    in World Editor (cliffs or pathing blockers), the gates only close their own corridor; the teleport buttons are the
    real lock. Check in game by walking a hero round a shut gate.
  - Not built: ~~Powder Run (`bc_powder`, needs the Black Powder item)~~ (2026-12-03, Black Powder `I587`, autotest
    `bc_quest_powder_run` passes in game), ~~the item rolls of the bandit rows (Roadwarden, Highwayman and Exile items
    do not exist yet)~~ (2026-12-03, `I588`-`I58D`, autotests `bc_reward_items_level_and_stats`, `bc_quest_reward_roll`
    pass in game). ~~Open: the vault drafts make these items pieces of the Roadwarden, Exile's and Highwayman's
    sets (with a Helm, Prayer Beads and Softsteps and set bonuses); the sets are not built, the items are plain uncommon.~~
    (2026-12-03, branch `feat/bandit-sets`: sets, the three crafted pieces `I590`-`I592`, their recipes and Cospar's Seal;
    see "Bandit sets" below.) ~~The port of Q8 / Q10 / Q11 to `QuestKit` with windows 10-20 / 15-27 and
    without the Q7 / Q9 condition~~ (2026-12-03, `quests/middlestone.lua`, autotests `ms_quest_*` pass in game, merged 2026-12-03).
  - Needs eyes on screen: the gate open animation (`ModifyGateBJ`) of `LTg3`, `ITg2`, `DTg3`; the trophy icons; King
    Alred's mark (his `QuestKit` mark is hidden while Q9 is not turned in or Q7 is in progress). The placeholder names
    "Spirit Warden" (`npn5`) and "Watch Keeper" (`Efur`) given by `rename` are read back in game (`chain_givers_renamed`).
  - Edge: Q7 turned in after Q9 puts a stray legacy "!" for Q9 on the King (legacy code). Vault notes not regenerated
    (`tools/vault_export.py`).
- The Deadly Way (2026-11-30, provisional placement, see `systems/quests_and_world.md`): not checked on screen: Grif `n5G0` is an `ncap` copy with "Is a Building" off and Targeted As `ground` (model, walk animation, selection circle and pathing unverified), the Bone Pile look (Skeletal Orc at 0.7 scale), creep pack spacing on the bare paint. Buying from the Gravewatch vendors is not covered by an autotest (script purchase orders are rejected, `libs.md`). `gg_rct_DeadlyWay` also covers an empty tail of the Balar plateau (x -16 700..-14 850, y -22 530..-23 250): a hero dying there revives in Gravewatch; shrink or split the rect when the owner terraforms.
- ~~Branch `deadly-way-creeps` (2026-11-30: `DeadlyWayCreeps`, `UnitDeltas` fields `attackCooldown`/`baseDamage`/`moveSpeed`) is plain-tested only, unverified in game~~ (merged; its eight `dw_*` autotests pass in game 2026-11-30 after one fix: a damage break now removes the channel ability, `stop` did not end the cast).

- ~~Boss mechanics (2026-11-30, branch `boss-mechanics`): the B5 toolkit and the Cospar/Askara redesign are unverified in game~~ (merged and verified in game 2026-11-30: every `cospar_*` / `askara_*` test and the five `fact_*` probes pass; `Boss.LANDED` stays 1.00, `BossFx.USE_IMAGES` stays false). Open, needs eyes on screen: ~~whether the image circle renders~~ (seen 2026-12-02, type 2), how the effect models look (goblin mine, fuse spark, shade anchor, ring missiles, `SPLK` / `AFOD` beams); every path is a stock asset path.
- Cospar Shockwave (2026-11-30, branch `cospar-shockwave`): autotests pass, visuals not reviewed: the two red dotted band edges, whether the stock `ShockwaveMissile.mdl` as a moved special effect looks like the spell (yaw set in radians, z at ground), and whether he visibly freezes for the 2 s precast. Damage `waveShare` 0.30 is a designer pick (the stock 75 was too small to dodge for); owner to confirm after a play test.
- ~~Branch `location-core` (2026-11-30: QuestKit `visit`/`collect`/`minLevel`/`items`, bounty bracket 41-60, `CreepRespawn.handOff`/`helper`, `GrifRules`) is plain-tested only, unverified in game~~ (merged, its six autotests pass in game 2026-11-30; `GrifRules` has no in-game use yet).
- ~~Cronk and Balar (branch `boss-mechanics-2`) are unverified in game~~ (merged, every `cronk_*` / `balar_*` test passes in game 2026-11-30: the leap lands on the locked end with pathing back on, the hunt slow takes H001 250 to 150 and restores 250). Open:
  - ~~`fight:slow` restores the `GetUnitMoveSpeed` value read at the first slow~~ (2026-12-07: `GetUnitMoveSpeed` is the live speed; boss slows are now a `UnitDeltas` source counted from the default speed).
  - Needs eyes on screen: the effect models (stock paths, none seen in game): prey mark `Other\HowlOfTerror\HowlTarget`, winded stars (now `Human\Thunderclap\ThunderclapTarget`, replaced the unsure `Orc\StasisTrap\StasisTotemTarget`), revive `Orc\FeralSpirit\feralspirittarget`, ice block `Undead\FreezingBreath\FreezingBreathTargetArt`, shattered glow `Undead\FrostArmor\FrostArmorTarget`, the `LEAS` wolf chain; and whether the game font draws the Cyrillic shell tag `ЛЁД %` (the `Ё` in particular).
- Difficulty (2026-11-29): ~~player-count difficulty by global auras A04F/A04V on a Neutral Aggressive dummy (attacks of hostile units only; attack speed too)~~ replaced by the `Difficulty` module (`systems/quests_and_world.md`). Open: A04F/A04V and their buffs B01F/B01G are unused object data (delete with `objedit delete-object` when convenient); creep HP scaling covers only the creep respawn set, so scripted spawns outside it (quest and event units) stay at their object HP.
- ~~Tier-2 core (branch `tier2-core`, 2026-11-30): unverified in game~~ (merged, every `tier2_*`, `helper_*` and `fact_tier2_*` test passes in game 2026-11-30; facts in `libs.md`). Found: `DummyCast` dummies spawn with 0 mana (fixed: the cast level costs nothing); stock cleave ignores `BlzSetEventDamage`, so Momentum must hit cleave targets by script.
- Tier-2 slice (2026-11-30: Rider, Sorcerer, Prophet, Defender live; `systems/heroes.md` "Tier-2 professions"), open:
  - Needs eyes on screen: the four mentor spots (chosen from the pathing map and doodad list, walkability checked by
    `tier2_mentors_placed_without_books`; the owner may move them), the Sanctuary ground effect
    (`NightElf\Tranquility\Tranquility.mdl`), the Crushing Blow / Shield Charge / Flamestrike effects, ~~Shield Wall
    without the Immolation flames~~ (the toggle is gone, revision 2), the Trample / Elemental Burst stock art with 0.01 s stun.
  - Frost Nova uses the stock frost slow (gameplay constants), not the design's 40 % for 3 s.
  - Resurrection ignores the boss "hero died" logic; a boss fight that counts living heroes sees the revived one again
    at once.
  - ~~Personal transition quests (`questDone`) are not done~~ (`Tier2Quests`, merged and green in game 2026-11-30;
    open: the F9 entry hidden from other players with `QuestSetEnabled(handle, GetLocalPlayer() == owner)` needs a
    multiplayer check). The 45+ town that should sell Book II is not done; every tier-2 mentor sells Book I and Book II
    meanwhile.
  - ~~Some saves gave no code (Lua error in the codec checksum, 32-bit floats)~~ (fixed 2026-11-30, integer-only
    checksum; the result is the same as before wherever the old float path worked, so earlier codes still load unless
    the old path had already gone wrong for them).
  - `A04E`, `A04A`, `A048`, `A04B` (old `H00M` hero abilities) and `A000,A005,A002,A003,A006` on `H00N` were only
    removed from the hero lists; the ability objects stay (some are used elsewhere).
- Tier-2 revision 2 core (branch `tier2-ult-core`, 2026-11-30), open:
  - Needs eyes on screen: the stock "Requires: Ultimate Tome (level 50)" tooltip line (the dark button itself was seen on
    a screen capture), the Ultimate Tome's `tomeRed` model and icon, the Thunderclap hit art of Shield Slam, the Shield
    Wall buff `B2D2` (a `Bbsk` copy with no art; check no red berserk glow).
  - ~~Bulwark `A2D1` showed the green missing-icon square (`PASBTNDefend.blp` does not exist)~~ (field removed, the stock
    Devotion Aura passive icon shows).
  - The other 13 tier-2 rows have no ultimate yet (follow-up agents, `design/tier2_skills.md` 0.2). Eight of them are
    done on `tier2-rev2-ults` (below).
- Tier-2 ultimates of revision 2 (branch `tier2-rev2-ults`, 2026-11-30: Plague Nova, War Drums, Maelstrom, Whirlwind,
  Meteor, Final Crescendo, Deadeye, Requiem), open:
  - Needs eyes on screen: the eight ult icons (`BTNPlagueCloud`, `BTNBloodLustOn`, `BTNCyclone`, `BTNWhirlwind`,
    `BTNInfernal`, `BTNCommand`, `BTNMarksmanship`, `BTNDeathAndDecay`) and the buff icons `B8W1`, `B8E1`, `B8H1`, `B8H2`,
    `B8M1`; the Plague Nova cast (`DeathandDecayTarget`) and the plague cloud over its targets (`PlagueCloudtarget`); the
    Maelstrom ward (Thunder Cloud's fog model, not scaled to the 400 radius); the Meteor telegraph ring, the Infernal
    birth model timing against the 1.5 s landing, and the burning ground (`LargeBuildingFire1`); Deadeye's red aim line;
    Whirlwind's Cyclone effect on the Rider while he moves and attacks; the Final Crescendo buff (`Bbsk` copy, check no red berserk glow).
  - ~~Whirlwind on Bladestorm `AOww` made the Rider magic immune~~ (orchestrator decision: rebased onto `ANcl`; the
    spin is a Cyclone target effect on the Rider, check it on screen).
  - The unlock tech `R2U0` is per player: a player holding two tier-2 heroes at once would share one lock state (not
    possible in normal play).
- Tier-2 revision 2, Fallen and Soul Warden (branch `tier2-rev2-melee`, 2026-11-30), open:
  - Needs eyes on screen: the Bear Mode / Wolf Mode buff icons (`BTNGrizzlyBear`, `BTNSpiritWolf`) on the Warden's buff
    bar and the floating "Bear mode" / "Wolf mode" texts (the wolf's dodge floats the common white "Dodge" since 2026-12-08, a block "Block"); the Primal Balance icon `PASBTNHardenedSkin`; the
    spirit bear (`ngz1` model) and wolves (`osw1`) and their blue tint; the Deathless Rage Unholy Frenzy art over the
    Fallen's head; the Rend blood art; that the Warden's (Wrath's) attack on the hero panel reads about 38 at level 40
    (stat line 2026-12-09; 41 on the 2026-12-02 template).
  - Balance to watch in play: since the stat line of 2026-12-09 Wolf mode needs about +19 AGI over STR from items at
    level 40 (STR 68, AGI 50; +31 on the 2026-12-02 template).
- Flaky in the full suite (2026-11-30, after the revision 2 merges): `grif_bind_spares_tank` failed once with "no
  rootbind warning" (483/484, no Lua errors); all twelve `grif_*` pass alone (14/14). Suspect state left by an earlier
  test (order dependent); not investigated.
- Flaky in the full suite (2026-12-02, after the b004 import): `cospar_charge_dazes_boss` failed once with "boss not dazed by a charge under it" (482/484); it passes alone. Same pattern as the Grif flake above: suspect state left by an earlier test.
- Tier-2 revision 2, healers (branch `tier2-rev2-healers`, 2026-11-30: Keeper, Prophet, Paladin), open:
  - Needs eyes on screen: the icons `BTNLocustSwarm.blp` (Insect Swarm), `BTNReplenishHealth.blp` (Holy Nova) and
    `BTNDivineIntervention.blp` (Divine Aegis) (a wrong path shows the green square); the Insect Swarm art (stock
    Silence area art from the dummy, Carrion Swarm hit per tick) and the 250 targeting circle; the Holy Nova art
    (Resurrect caster art at the Prophet, Holy Bolt on each target); the Divine Shield model on an aegis target and that it
    goes away at the end; the dark ult buttons of Grove Guardian, Resurrection and Divine Aegis.
  - Divine Aegis does not block life taken with `SetWidgetLife` (Spirit Link's share, Blood Pact); a Spirit Link member
    under the aegis still loses its share when another member is hit.
- Tier-2 batch A (2026-11-30, branch `tier2-batch-a`: Fallen, Paladin, Overlord, Warcrafter, The Seer), open:
  - ~~Nothing of it has run in game~~ (merged; every `tier2_skills_a` test, the generated `profession_*` tests of the five
    rows, `tier2_books_on_real_rows`, `tier2_mentors_placed_and_sell_books` and the save tests pass in game 2026-11-30 after
    object fixes: A2O1 `Ndr1` 0.0001 (`drain` is refused at 0), A2W5 `Slo1`/`Slo2` negative (positive sped enemies up),
    A2E3 `areq` cleared (the stock requirement refused `lightningshield`); code: the Thunder Cloud slow buff is removed
    when the cloud ends). The attack-speed part of the Thunder Cloud slow is set but not measured.
  - ~~Mentors `h2M5`..`h2M9` only in `src/generated/units.lua`~~ (also in `war3mapUnits.doo`; `h2M6` moved to (1000, 2000),
    650+ from every mentor incl. batch B's `h2MC` (685, 1205)). Needs eyes on screen: the five spots.
  - Guessed art paths (a wrong one shows a placeholder, nothing breaks): Warcrafter / `h2M8` model
    `units\demon\ChaosWarlock\ChaosWarlock.mdl` and icon `BTNChaosWarlock.blp`, War Banner ward model
    `Objects\InventoryItems\BattleStandard\BattleStandard.mdl`, Thunder Cloud ward model `CloudOfFog.mdl`, icon
    `BTNOrcBattleStandard.blp`.
  - The Fallen mentor model is the Ghoul, like the restored H000 (Padshii art); the owner may want a better Fallen model.
  - ~~The Padshii abilities (`A04C`, `A04J`, `A04K`, `A04M`, `A04N`, `A04O`-`A04S`, `A04U`) and the old H00P abilities
    (`A04I`, `A047`, `A04H`, `A04G`) are unused now~~ (deleted 2026-11-30 with buffs `B01D`/`B01E`, owner decision).
- Tier-2 batch B (2026-11-30, branch `tier2-batch-b`: Soul Warden, Keeper, Herald, Sniper, Damned), open:
  - ~~Nothing of it has run in game~~ (merged; every `tier2_skills_b` test, the generated `profession_*` tests of the five
    rows, `tier2_books_on_real_rows`, `tier2_mentors_placed_and_sell_books` and the save tests pass in game 2026-11-30;
    every `ANcl` order string, `Absk` with `areq` cleared, `AUcs` fields, the `ACsw` dummy slow, the hidden `A2H5` aura,
    the `hgry` hawk and `BOwk` work as built). Fixes: Spirit Form also writes `UNIT_RF_SCALING_VALUE` (SetUnitScale
    alone left the field at 1.0); test-only fixes for paused dummies (buffs do not expire), Inner Fire recasts and the
    hawk's hits on shredded armor (`libs.md`).
  - ~~Mentors `h2MA`..`h2ME` only in `src/generated/units.lua`~~ (also in `war3mapUnits.doo`; `h2ME` moved from
    (3490, -12950), 438 from a spider camp, to (3000, -12250)). Needs eyes on screen: the five spots.
  - Recasting Lifebloom by hand on an ally that already has it: in the test the hero kept the `innerfire` order after a
    cast and ignored the same order until a `stop` (`libs.md`); check that a player's second click casts.
  - Needs eyes on screen: Spirit Leap arc and landing, Spirit Form scale, Barkskin/Lifebloom/bloom effects, the treant,
    the Piercing Shot missile (`MoonPriestessMissile`), the hawk, the Drain Spirit `DRAL` tether, the crit text.
  - Gallery units `H00X`, `H00Q`, `H023` lost their `uhab` lists with the hero data (they never used them).
- Professions (2026-11-29, tier-1 wiring):
  - ~~Bard is not wired~~ (wired 2026-11-29 with stock Wind Walk `AOwk` as its third skill). ~~`AOwk` has 3 levels~~ (replaced in place by the 5-level copy `A05T`; Bard was never released with `AOwk`, so no save-version bump).
  - ~~Fallen `H000` has no profession row~~ (tier-2 batch A: Fallen and the Warcrafter hero `H2W0` exist as rows; the Padshii code stays deleted). The owner replaced the stock gallery units with custom ones on 2026-12-01.
  - ~~Skill books for levels 4 and 5 do not exist yet~~ (`I037` tier 4, `I038` tier 5, sold with `I02Y`/`I035` by the Frozen Valley vendor `n01B`, 2026-11-29). Boss drops of books are still to do.
  - ~~Skills with only 3 or 4 data levels~~ (all 33 profession skills have 5 levels since 2026-11-29; 23 extended by extrapolation, numbers for owner review in the owner's Claude Docs project page (https://claude.ai/artifact/1FVkXFUCaBWyuMiEZCENJb), tab "Скиллы по уровням").
  - Object data vs tooltip: ~~A01H Storm Magic has no level 1 damage and no level 5 entry~~ (data now 150/200/250/300/350 like the tooltip; stun 1/1/1.5/1.5/1.5 s in data and tooltip, owner 2026-11-29); ~~A00R Regeneration heals 100/150/200/250~~ (data now 150/180/220/260/300 like the tooltip); ~~A00S cooldown 15/10/5 vs tooltip 12/10/8~~ (data follows the tooltip); ~~A01M Fire Magic is Rejuvenation with negative healing on enemies~~ (Shadow Strike base, scripted DoT); A008 Steel Armor: the alfa_test Knight trigger also gave +STR, not ported (the tooltip only promises armor).
  - ~~The 18 new skills are verified in game only for grant and level count, not cast~~ (balance 2026-11-29: every damage/heal skill is scripted and cast-tested, `balance_skill_<code>`). ~~A01M Fire Magic is Rejuvenation with negative healing (unverified that it damages)~~ (scripted DoT).
- Balance 2026-11-29 (skill formulas, boss HP, VP armor), left open:
  - Frozen Valley items (block 3) must follow the new armor rule: 15 VP per armor point, at most item level / 5 + 2 armor per item (`systems/game_systems.md`). Existing items keep their armor.
  - ~~Absolute boss mechanics were not rescaled with the new boss HP: Noaru bird kill −150 life and bird arrival +500, Amatista cocoon 350 + 200 per hero, Cronk wolves 1800 HP~~ (owner 2026-11-29: shares of the boss's current max HP, `bosses/shares.lua`, see `systems/bosses.md`). ~~Cronk's wolves (6336 HP each for one player) and the Amatista cocoon (1606) are too tanky (owner 2026-11-30)~~ (add HP is sized against the one-player boss HP now: wolf 1800, cocoon 550, Noaru bird 600 for one player, x2 for three).
  - ~~**A01M Fire Magic and A00R Regeneration (both `Arej` Rejuvenation copies) cannot be cast by order**: `IssueTargetOrder(hero, "rejuvination", target)` and the order id are refused on any target (enemy/ally/self, wounded, unpaused); only an immediate order is accepted and it casts nothing (`balance_skill_A01M`, `balance_skill_A00R` fail). Their scripts (DoT/HoT shapes, proven by A01I/A00W/A01F/A01R) never run. Probably uncastable in game too; check the cast type in the editor, or rebase them on another ability (e.g. Acid Bomb / Inner Fire like their siblings). Their target lists were also invalid (`enemy`, `vuln`, `invu`) and were fixed to `ground,enemies,neutral,organic` / `air,ground,friend,self,vulnerable,invulnerable,organic`.~~ (rebased in place with `objedit rebase`: A01M on Shadow Strike `AEsh`, A00R on Inner Fire `Ainf`, stock amounts zeroed; cast-tested).
  - Mob bench for 3 players, 2026-11-30 (owner: balance for 3 players, bots only against mobs, bosses after play tests), left open:
    - Archer is the weakest 1 on 1: its attack kills a zone creep in 7 to 13 s and it died to the level 42 creep; Archery is back at 20..40 % (not re-measured), and its skills still cost more attack time than they deal on one target (Arrow Fan is an AoE).
    - Knight kills a creep in 14 to 27 s from level 10 (tank, fine in a party); heroes above level 25 wear level 25 gear until the Frozen Valley items exist, so levels 33 to 42 read low for every role.
    - The level 17 Poisonous spider `n00D` summons spiderlings (`A02N`) and poisons, so it deals 40 to 55 DPS to an unarmored hero where the curve says 30; casters and the Archer lose 60 to 100 % HP to one.
    - Bosses were not tuned: by the party DPS the bench measured (50 to 125), x2 boss HP for 3 players means 100 to 170 s for Vulfern, Bernaoz and Taro'zulag but 4 to 7 min from Noaru up. Check in the play test before touching `Difficulty.TABLE.bossHp`.
    - Tank armor cap (Steel Armor + gear) not done: for 3 players the Knight already dies to 3 creeps of its level in 34 to 55 s.
  - A01O Stream of Light targets heroes only (`atar` has `hero`), as before.
  - A05T backstab relies on the Wind Walk buff still being on when `EVENT_PLAYER_UNIT_ATTACKED` fires (checked by `balance_skill_A05T_backstab`).
  - The proposal also changed stuns of A009 (0.5..1.5 s) and A01J (1..1.5 s) and the cooldowns of A01I (8), A01D (15), A01N L5 (7), A016 (5), A00R (12) besides the ones the owner listed; applied as in `proposal_skills.csv`.
- Cast time core (2026-12-03, branch `feat/cast-core`, plan steps 0-2 of `design/cast_time.md`; `Cast`, `CastBar`,
  `Spells.onCast`; Resurrection and Deadeye ported). Open:
  - Not seen on screen: the cast bar (two `SIMPLESTATUSBAR` frames at (0.40, 0.19), 0.20 x 0.014, dark background by
    vertex colour, yellow / green / red team-colour fill, label above) at 16:9 and 4:3, and whether it overlaps the
    command card or the portrait; ~~the bar over the caster~~ (removed 2026-12-03, owner: no bar over heroes).
  - Felt cast time = hero cast point (0.3-0.5 s, before `SPELL_EFFECT`) + cast time; the bar covers only the second part.
  - A potion used during a cast interrupts it (engine, P6); nothing is spent, but players may find it harsh.
  - ~~`CastBar.overhead(unit, label, seconds)` for boss windups (design 3.1) not built.~~ Built, see the next item.
  - Not multiplayer-tested (single-player autotests only); the local blocks only set frame visibility, value, text,
    texture and text-tag visibility.
- Boss cast bars (2026-12-03, branch `feat/boss-cast-bar`; `CastBar.overhead`, `fight:castBar`, nine windups wired;
  ~~autotests `boss_cast_bar_*` not yet run in game~~ 2026-12-03: all pass). Open:
  - ~~Not seen on screen~~ (2026-12-03 captures `~/Downloads/claude/restoria/screens/boss_cast_bar_*.png`, Cospar and
    Cronk: the cells touched the health bar at `lineHeight - 85`; now cells `- 100`, label `- 138`, just under the
    health bar, clear of the boss line, readable over the model's top). Not seen: Grif (line height 360), Balar's
    shell tag (`ICE` since 2026-12-03) next to the bar, a crowded fight.
  - One bar per unit: a windup that starts during another one replaces its bar (Cronk's hunt during a breath warning,
    Grif's rootbind and deadfall, a Balar shell during an avalanche warning); the first windup still lands without a bar.
  - Not wired, by choice: Cospar's Powder Charges fuse and his assassins' 4 s aim, Askara's Soul Link, Grif's uproot,
    Noaru's ultimate, Amatista's eggs (`bosses.md`). Owner may want the charges or the aim on a bar of their own.
  - Not multiplayer-tested: the label's `SetTextTagVisibility` / position and the bar's alpha, scale and position run with local values.
- Overhead cast bar model (2026-12-03, branch `feat/cast-bar-model`; boss windups and other players' hero casts draw
  `ProgressCastingBar.mdx` as a special effect, the text cells are gone, design `cast_time.md` 5.1; captures
  `~/Downloads/claude/restoria/screens/cast_bar_model_*.png`: three zooms for Cospar and Cronk, all nine windups at
  50 % (`cast_bar_model_all_*`), a hero cast at zoom 1000 and default (`cast_bar_model_hero_*`)). Open:
  - The label and the right end of a boss bar can be covered by the health bars of heroes and guards standing in front
    of the boss, and by a zone title (Grif's Rootbind label under "The Deadly Way"); health bars and zone titles draw
    over text tags and effects.
  - ~~Hero bar height fitted on `H001`~~ (hero bar removed 2026-12-03). At `-zoom 1000` the boss bar's gap under the
    health bar is about twice the default one.
  - Not tested: fog of war / black mask on the effect (alpha 0 without vision is set by `CastBar`), World Editor keeping the
    import (`war3map.imp` entry added by `tools/war3imp.py`, round trip not done).
- Cast mana on success and a 60 FPS cast bar (2026-12-08, branch `feat/cast-mana-fps`, `design/cast_time.md` 5.3;
  G10 run: all 50 `cast_*` tests green; first run the bar redrew 16 times a second because `Clock.now` moves in 1/16 s
  steps, now on `Clock.fine`, 60 a second, 84fb866). Open:
  - ~~Not shown in game: that the engine's charge comes before `Cast.begin` gives it back for every `Cast` skill~~ (G10:
    on every `Cast` skill an interrupted cast keeps its mana, a finished one pays once; `systems/libs.md` "G10").
    Whether the mana bar flickers for one frame at the start: not looked for on screen.
  - Every other `Clock.now` user (cooldowns, buff timers, cast deadlines on the 0.05 s rule tick, boss timers, tests' `AT_Now`)
    still reads time in 1/16 s steps (float32 timer reals on the 1e6 s timer). Moving `Clock.now` onto the `Clock.fine`
    scheme would make every timestamp precise; it touches the whole game, so it waits for a full suite.
  - A burn that drops the caster below the cost and regeneration that lifts it back within one 0.05 s tick is missed.
  - A caster at full mana now ends a cast at max minus the cost instead of regenerating during the cast (the cost
    was in the pool the whole time); at most cast time x mana regeneration, a few points.
  - Not seen on screen: smoothness of the 60 redraws a second in motion, and whether the multiplayer network turn makes
    the timer fire in bursts. ~~The "Not enough mana" red flash~~ (capture `cast_bar_no_mana`: red fill, the text reads).
- Tier-2 cast times (2026-12-03, branch `feat/cast-t2`, plan steps 3-4 of `design/cast_time.md`, section 5.2: A2E1,
  A2S1, A2K3 1.5 s; ults A2S5, A2E5, A2O4, A2K2 2.0 s; A2S1 and A2K3 rebased to `ANcl`; the 37 selected autotests,
  `cast_t2_*` and the changed `balance_skill_*` / `tier2_*`, pass in game on macOS, no Lua errors). Open:
  - Not seen on screen: Flamestrike's script art (`FlameStrikeTarget` marker during the 0.8 s, `FlameStrike1` pillar,
    `FlameStrikeEmbers` for 3 s) against the old stock look; its stock buff icon `BHfs` and stock sound are gone. The
    hero's animation during the 1.5-2 s hold (`aani` `spell` plays once, then the hero stands) on Sorcerer, Seer,
    Keeper and Overlord models. The area cursor of Flamestrike (Ncl3 3 with `aare` 225).
  - A2S1 range 800 and A2K3 level-5 mana 75 were stock values of the old bases (`AHfs`, `AEer`) that World Editor had
    pruned; set from memory of the stock data, not read from the game files.
  - Meteor now takes cast point + 2.0 s + its 1.5 s fall: about 4 s from the order to the impact (owner kept the fall).
  - No balance compensation for the cast time (owner): these casters lose auto-attack time and can be interrupted.
- Hold to move (2026-12-04, merged 1877ecb, test build b011, `systems/game_systems.md` "Hold to move"): right button
  held after a ground click keeps the clicked units walking after the cursor; `-holdmove` toggles it per player.
  Autotests `hold_move_*` feed the mouse handlers directly: 6/6 on macOS, and the mouse triggers register at init with
  no Lua error. Open:
  - Needs the owner's hand: the real mouse (hold, drag, release, a click on an enemy, an item and an NPC, the minimap,
    releasing over the console), in single player and in a multiplayer game (lag, desync).
  - Engine assumptions not verified (`systems/libs.md`, "Mouse events"): cursor readings over UI and off the map, the
    order of mouse-down and smart order, move events while dragging, a missed mouse-up over UI, the network cost of
    mouse-move events and whether disabling the trigger cuts it.
  - Decisions to confirm: a foreign order drops only the unit that got it (the pet follow script's order would otherwise
    stop the hero); a player's spell order ends following for that hero instead of pausing it; the toggle is not saved.
  - Click arrows while following (2026-12-04, merged fc29ea4, test build b012): stock confirmation model tinted green,
    throttled to one per 0.35 s, for the holder only. In game: `hold_move_arrows_*` 3/3; the captures
    `hold_move_arrows{,_t45,_t54}{,_crop}.png` show the engine's arrows in green on the ground at normal size, a speck at
    0.54 s (the 0.55 s cut is invisible). Not shown: the empty model path for other players (multiplayer, owner).

- Boss damage meter (2026-12-04, merged 0091268, test build b011, `systems/bosses.md` "Boss damage meter").
  Autotests `boss_meter_*` 7/7 on macOS; close button, frame visibility, alpha and resize confirmed (`systems/libs.md`);
  captures show a readable table (rows apart, columns aligned, icon and bars visible, nothing covered). Open:
  - Needs the owner's hand: whether the plate swallows a right-click on the world under it while the panel is up (30 s);
    a real mouse click on the close icon.
  - Needs eyes on screen: `999.9k` in the title, the position at 16:9 and against the expanded multiboard with 7
    players. ~~A long boss name (Grif) in the title~~ (2026-12-08: Grif's `Boss.define` name is "Grif" now, the title
    went to the unit name's second line; the longest meter name is "Taro'zulag").
  - Rules to confirm with the owner: heals count only inside the fight's area (arena rect or leash radius); damage to
    adds counts only for units the fight tracks (`fight:spawn/track`); a kill nobody damaged shows nothing; the panel
    also pops during other autotests that kill bosses.

- Bandit quest counts and order (2026-12-07, branch `fix/bandit-quests`, `systems/quests_and_world.md` "QuestKit" Progress):
  Bandit Camps quest item chances halved (Sealed Orders 12.5 %, Stolen Goods 17.5 %, Black Powder 37.5 %); every
  `QuestKit` kill and collect quest shows `n/m` in its F9 line, a collect pickup prints `<item> n/m`. Open:
  - Noah's and Erida's repeatables open only after their one-time quests are completed (`pass` with a quest list).
  - ~~Not yet run in game: `bc_quest_collect_progress`, `bc_quest_repeatables_after_one_shots`, `bc_quest_powder_run`~~
    (2026-12-07: all pass; a pickup merged into a stack printed no count line, fixed 13425b8).
  - Needs eyes on screen: the F9 line follows the count (an unverified engine fact in `systems/libs.md`).
  - The F9 log is shared, so a collect quest shows the most one hero carries; each player's chat line shows his own.

- Combat stats (2026-12-07, merged 2026-12-08): ~~not yet seen in game: what a zeroed attack still does; whether a stock
  `AOcr` with 0 % chance (A012) shows anything; the size and colour of the yellow crit numbers~~ (2026-12-08: A012 makes no
  engine crit; crit numbers gold, larger, above the health bar, readable on grass and snow; `systems/libs.md` "Combat stats";
  since `feat/crit-popup` crits pop in an accented colour of their source instead of gold).
  - Known limit (no workaround yet): a dodged or parried auto attack still carries the attacker's engine on-hit effects.
    A creep's bash (`ACbh` / `ANbh` on nerw n008 n00G n00W) still stuns the hero and deals its bonus damage, poison
    (`ACvs`, slow poison) still ticks, an orb of frost still slows, `ACct` creeps still float their red `N!` crit text next
    to "Dodge", and cleave still splashes neighbours from the full amount. A fix would need the avoid roll before the
    engine's own effects (e.g. turning those creep abilities into scripted procs).
  - Needs the owner's eyes: crit numbers, Dodge / Parry and Block (now 50 above its number, capture `block_tag`) in a
    real fight (several attackers, 16:9), and the red engine `N!` next to "Dodge" on `ACct` creeps.
  - Crit pop (`feat/crit-popup`, 2026-12-08): G10 run green (`crit_pop_*`, `heal_power_and_text`); on captures the crit
    is a clearly larger number than the plain hit next to it, does not move after its kick, fades from 0.9 s; red, blue
    and green read on grass and snow. Colours and curve unchanged (crit 100/20/20, 100/100/100, 45/60/100, 30/100/30): the
    crit is told apart by size, its colour is the same family as the normal number and barely stronger. Needs the
    owner: whether the pop reads as a pop in motion (stills cannot show it) and whether the crit colours should be more
    accented.

- Grif's name and item tints (2026-12-08, branch `fix/grif-name-item-tint`, `systems/bosses.md` Grif "Name",
  `systems/game_systems.md` "Item quality" Model tint). G10 run: the five tests green. Open:
  - ~~Whether `BlzGetItemIntegerField(ITEM_IF_TINTING_COLOR_*)` reads the object tint~~ (it does). Not captured: the
    inventory icon and the shop button (icons are textures, expected untinted).
  - ~~The four tints on the stock model~~ (capture `item_tint_tiers`: white, green, blue, orange chests, detail kept; table
    unchanged). Grif's unit panel shows only "Grif" (olive): the grey title on the second line does not show there, as
    for Amatista; the name plate on hover was not captured. Balar's object data name misses its `|r` after "Balar".
- Panel borders (2026-12-08, G10, `systems/game_systems.md` "Stat panel" Border): the stat panel and the boss meter have
  the gold tooltip edge. Needs the owner: 16:9 and multiplayer (frames are created for everyone, shown locally); World
  Editor keeping the three new imports (`RestoriaPanelBorder.fdf` / `.toc`, `RestoriaClear.blp`, listed in `war3map.imp`).
- Save slots (2026-12-10, merged in G11c d852d1b, `design/save_slots.md`): file read, sync and slot logic run in the
  single-player autotest only. The start menu was looked at on macOS (`screens/save_menu_start.png`: a 12-char name with
  "Soul Warden 87" fits once the play time is dropped from labels over 32 chars, bc1aa0f). Owner checks that need a
  second client, Windows or a replay:
  - E5: two clients (LAN or Battle.net custom game), each with 3 slots: both tables arrive on both, `-load <name>` and
    the `-load` menu and the start hint line work on each, then ~10 min of play and `-save`, no desync.
  - E7: single player logged in vs offline: which `GetPlayerName` names the folder; on Windows the folder appears under
    `OneDrive\Документы\Warcraft III\CustomMapData\RestoriaORPG\<name>\`.
  - E8: watch the replay of E5 and, if possible, reconnect a client during E5: the recorded sync data recreates the
    heroes, local reads during the replay do no harm.
- ~~Save slots: a slot file whose Lua user code raises crashes the game inside `Preloader`~~ (2026-12-10, macOS) fixed
  in code (`feat/save-slots-2`). G13 (2026-12-10): the probe ran; a garbage line, a missing `endfunction` and an unknown
  native in the JASS form crash the game too (`systems/libs.md`), so the read guard below is in (`reading.txt`,
  `systems/game_systems.md` "Crash guard", tests `slots_crash_guard`, `slots_crash_guard_probe`); open: a hand-broken
  `reading.txt` itself crashes every start (delete the file). Original note: slot files are written in plain JASS (payload in `SetPlayerName(Player(12..15),
  ...)` lines, no user code); old Lua-form files are still read (they can still crash if hand-broken, and are rewritten by
  the next `-save` to that slot). Open: run `--only slots_broken_file_probe` alone. It writes four broken JASS files
  (garbage line, unclosed quote, no `endfunction`, unknown native) and logs `FACT broken_file_<variant>` for each, an
  `INFO PROBE reading <variant>` line before each read, then a boot with broken slots 2-4 next to a good slot 1. The
  code handles "skipped" (missing slot), "raised into the map" (damaged) and "read garbage" (damaged). If a variant
  crashes the game: the last `INFO PROBE` line names it; fallback is a read guard (write `reading.txt` = slot number
  before each local read, empty after the boot; at the next start a slot named there is skipped and shown as damaged
  until `-delete #N`).
- Save slots autosave (`feat/save-slots-2`; G13 2026-12-10: `slots_autosave_data`, `slots_autosave` pass in game, the
  level-up assumption held). Was assumed: `SetHeroLevel` fires `EVENT_PLAYER_HERO_LEVEL` synchronously, so the load's own level-ups are ignored
  (`slots_autosave` checks "the levels a load sets do not autosave"; if events come later, a load also refreshes the
  autosave with the loaded hero, harmless). ~~Owner question: should the autosave bind items like `-save`?~~
  (2026-12-10, `feat/autosave-toggle`: yes, `AUTOSAVE_BINDS = true`, plus `-autosave off/on` per player;
  `slots_autosave_toggle` passes in game, G14 2026-12-10.) Multiplayer (E5) should include one autosave on each client.
- `-autosave off` lasts one game (owner ruling 2026-12-10): every game starts with the autosave on. A per-player
  preference file next to the slots (read with the slot table, written by the command) is a possible later change.
- Save slots, known gaps (round-2 review, no code): a broken slot file that reads as "missing" counts as an empty slot,
  so the next `-save` into it overwrites the hand-edited file without a backup (nothing readable to copy). The menu
  button of the autosave loads whatever the autosave holds at click time (an autosave between opening the menu and the
  click loads the newer one).
- Save codec, 64-bit plain Lua vs the game (found 2026-12-10, codec not changed): for some payloads the two compute
  different check digits. The game re-encodes the values of the literal `V1_BERSERK` of `tests/save_load_test.lua` for
  "Tester" as `...-xTgK-ZUbw` instead of `...-xTpD-ZUbw`, so both literal codes there load only in plain Lua; a real
  code written by the old `-save` in game (`Игрок`, Elf 50) loads in game and fails in plain Lua; `{1, 2, 3}` encodes
  the same in both. Every code a player has was made in game, so in-game loading is unaffected (`slots_old_codes_load`,
  `save_codec_many_codes_round_trip`). Cause (`systems/libs.md` "Files and sync"): only the game takes the `hash < 0`
  branch of `checksumOf`, where `WRAP` acts as 2^32 mod 28^6 + 160, so a negative-hash code stores the unsigned check
  + 160; pinned by `slots_codec_negative_hash_fact`. Never change it in the game (it would break existing codes); later
  task: make plain Lua reproduce the game's value so plain tests of literal codes mean something.
  - Owner check on Windows (with E7): the quirk comes from engine floats, so Windows may compute another value. Load
    the Mac-made code `hwsa-aspg-i2xr-Vipf-EA6u-ZVHF-gMpx-n8AH-AJWG-dUyo-xTgK-ZUbw` as a player named `Tester` (or run
    `slots_codec_negative_hash_fact` there): it must load a Berserk level 17. If it fails, about half of all codes made
    on one OS show as damaged on the other, and in a mixed-OS game `-load` would run on some clients only (desync).

- Caster rebalance (2026-12-09, `design/caster_rebalance.md` 6, branch `feat/caster-rebalance`): nine fillers with
  cooldown = cast, Casting Speed cap 50 % (removed 2026-12-10, `fix/casting-speed-no-cap`), filler stun / root lock, Soul Siphon channel filler, Wellspring budget. Open:
  - Bench before / after (`prepare --bench --players 3 --only bench_pads`, then `bench_bosses`): per caster creep TTK and
    boss time within 10 % of the model (design 4.2); the bench now casts fillers last.
  - Vault: ~~`tools/vault_export.py`~~ (G11b, 2026-12-10: no skill notes are generated, nothing moved); the changelog
    line is still open.
  - Casting Speed item price 2 -> 5 VP per 1 % (design open question 5) for the next item pass.
  - G11b captures (`~/Downloads/claude/restoria/screens/`): `caster_filler_second_cast` (second Ice Magic at half speed,
    bar "Ice Magic 2.1" filling, the button dark with its cooldown count), `stat_panel_casting_cap` ("50.0 % (cap 50 %)"
    fits the Spell column, about one character of gap to the label; the cap text is gone since 2026-12-10, the capture is
    now `stat_panel_casting_speed` with "80.0 %"), `frost_nova_land` / `frost_nova_slow` (nova art
    on the main target, 117 main / 54 splash, the pack tinted blue; `A3E6`'s stock area slows the whole pack within 250,
    not only the main target, as the old Frost Nova did). Needs the owner's eyes: the button lighting up at the landing
    in real play, Soul Siphon ending at the 8th pulse with Casting Speed; in a 3-player game whether the key-press delay
    makes fillers feel sluggish (spell queue, open question 3).

- Base hero fillers (2026-12-10, `design/caster_rebalance.md` 7, branch `feat/base-hero-fillers`): A000 Weak healing,
  A001 Magical strike and A003 Nature Strike are fillers. G13 2026-12-10: `cast_t1_*`, `heal_high_elf_a000`,
  `cs_casting_speed`, `elf_strikes_scale_with_level` pass in game; `cast_t1_A003_locked_hits_at_once` shows a locked
  Nature Strike has no missile and lands at the finish. Needs the owner's eyes: the bolt art of a locked cast.

## Decisions for the owner
- Avoidance cap (2026-12-07, `feat/combat-stats`): Dodge + Parry together avoid at most 50 % of auto attacks
  (`CombatStats.AVOID_CAP`, coordinator ruling); Block (Druid Armour, Bear-mode Primal Balance) is outside the cap, the
  wolf's dodge inside it (run in game 2026-12-08). The owner's question in the stats
  research (a cap on Dodge + Parry + Block for tanks) is still open.
- Elixirs (2026-12-02): ~~tier 1 `I017` heals 125 when the hero drinks it (stock `AIh1` modified to 125) but 150 when the pet uses it (`PET_POTIONS` in `heroes/pet.lua`), and its tooltip says 150~~ (2026-12-03, owner: 125 for hero, pet and tooltip; `tests/item_rules_test.py` checks all tiers). Tier amounts and prices (300 / 600 / 1000 HP, 120 / 240 / 400 MP; 45-270 gold) are a designer pick, not balanced against hero HP.
- A01K Deception of Death: ~~the tooltip says cooldown 18 s, the object data has 12 s~~ (tooltip fixed to 12 s via `objedit`). A01K's scripted half of the damage and A016's heal amount ignore spell power, matching their tooltips' plain numbers (A016's heal still gets heal power through `Heal.apply`).
- ~~A loaded profession hero still gets no profession skills until save v2~~ (block 9: save v2 restores profession skills with their book levels and learned base-hero skills).
- Save v2 checks base-skill levels against the gameplay-constant level skip (level n needs hero level 2n - 1). If a base skill ever gets its own required level or skip in object data, `SKILL_LEVEL_SKIP` in `save_load.lua` must follow, or its codes are rejected.

- Zone areas (`WorldZones.LIST` in `world/world_zones.lua`, 2026-12-02) are provisional boxes drawn from creep positions; the owner checks them on the map. Open: whether the Taro'zulag gate area and the roads between Great Forest zones need their own zone, and whether Gravewatch NPC/shop names follow the Deadway Camp rename.
- ~~Zone title frame (`world/zone_titles.lua`): size and position not yet seen on screen~~ (2026-12-03: scaled 1.7 with a shadow copy, seen over grass, snow and town).

## Open bugs
- Vault: 31 old item notes stand next to the notes of their renamed items (`vault_export.py` prints `rename skipped,
  both notes exist`, e.g. `The Wolfern Trophy` / `Wolfern Trophy`, `The Reinforcement Stone` / `Enhancement Stone`).
  Older than G11b; the stale twin keeps its old generated block. Needs: the owner merges or deletes the old twins (they
  may carry his text), then the export moves nothing.
- ~~Hero and pet can share one `Inventory` struct~~ (found 2026-12-10, G11a; fixed in G11c, e937287). Cause: a removed
  pet's unit index keeps `s__Inventory_inventory` = its freed vector id; UnitDex hands the index to the next unit (a
  new hero) and the vector id to the next pet's bags, and `s__Inventory_addItem` wrote every pickup into
  `inventory[this]` without the `IsUnitInGroup` check its other branch has, so the hero's items were linked into the
  pet's bag 0 and saved a second time in the pet section (duplication on `-load`). A real game hit it on a second
  `-load` (or any pet removal) followed by a pickup and a save. Fix: both bag writes in `addItem` need the unit in
  `s__Inventory_GROUP`, `flush` clears the pointer. Tests: `inventory_reused_index_no_bag_link` (failed before: hero,
  removed owner and new pet all on vector 2), `--only save_load_v2_limits,bs_save_load_round_trip` passes.
- ~~Autotest `dw_unique_splinter` fails when run alone~~ (2026-12-03, dbb892d: alone, the level-1 hero from `pick_human` waits at the village spawn and auto-attacks the hostile neighbour at about 2 s, so the wait for its life drop ended before any Splinter; the test pauses the player's other units near the spot; passes alone 3 of 3).
- wc3-forge v1.0.7 on the Windows machine has no object metadata: `objects_*_get` returns no fields, `objects_*_fields_meta` returns `[]`, `set_field` fails ("unknown field ... not in AbilityMetaData.slk"), and a `map_save` after any object edit rewrites `war3map.w3a`/`w3u`/`w3h` with field types guessed from the values (whole-valued reals and numeric names become integers). Object edits therefore go through `tools/objedit.py` (`ai_docs/tools.md`). ~~Delete Padshii object data~~ (done with `objedit`: H000; A04J, A04K, A04M, A04N, A04U, A04O–A04S, A04C; buffs B01D, B01E; kept B01B/B01C, used by A04E on H00M and A049 on Elfie, and A04L, an unreferenced default spellbook). ~~Drop the `R000` requirement from A012, A01R, A00V, A017~~ (done 2026-11-29 with `objedit`: `areq` empty, `arqa` deleted). Placed-unit edits are fine: the `units_delete` change to `war3mapUnits.doo` was verified to remove exactly one 111-byte record.

- Left open by block 10 (behaviour, not leaks; details in the "Suspicious code" sections): ~~Noaru's Banish dummy is removed in the frame it is ordered; Noaru's 35 s bird loop overwrites a living bird~~ (fixed in B4); vote kick: `ORPGamer` name backdoor, kick needs exactly `players - 1` Yes votes. `ovo.lua` (rune puzzle) still uses locations and leaks one effect.

## Object data edits pending
- ~~Skill tooltips "Grows every 5 levels."~~ (done with `objedit`): the extended tooltips (`aub1`, inline in `war3map.w3a`) of A01I, A01J, A01K, A016, A01O, A01P and A008, A009, A00Q, A00R, A00S, A00W, A014, A015, A018, A019, A01A, A01B, A01C, A01D, A01E, A01F, A01G, A01H, A01L, A01M, A01N now end in `|cffffcc00Upgraded with Spellbooks. |r`. The `war3map.wts` strings with the old tooltip texts are orphans (nothing references them) and were left alone.
- ~~Skill book typos~~ (done): `I02Y` / `I035` description and extended tooltip (TRIGSTR 5638/5639, 5642/5643) say "Only profession classes"; TRIGSTR_5634 says "Only profession heroes can use this Spellbook."

## Dead code
- GUI Unit Event / Bribe damage engine variables (`udg_UnitIndexEvent`, `udg_DeathEvent`, `udg_DamageEvent`, `udg_AfterDamageEvent`, `udg_DamageEvent*`, `udg_DamageType*`, `udg_UDex*`) the 7 `udg_heal_*`/`udg_regen_*` arrays and `udg_Recipe_ItemAmount_1..6` are still declared (the arrays because the generated `InitGlobals` writes them) but nothing reads them since blocks 3 and 5.

## Fixed during the refactor
- Drops (items block part 1, 2026-11-30): one `Drops` module (`systems/drops.lua`) replaces IDSetup/IDInit, IDBSetup/IDBInit, Trophy, the preplaced Vulfern/Bernaoz/Taro tables and `Boss.define` `loot`. Sowuh `n006` and Wild Owl `n003` drop again (the row count stopped at 8); the mis-indexed chances are fixed (`n001` I00I, `n00D` I02E and I00L, third item of `n006`/`n003` now 5 %); every boss kill, first or respawned, rolls one data row exactly once; the creep drop location no longer leaks.
- Bosses B1: Vulfern's retarget/berserk reacts only to the Vulfern unit (any `n004` used to) and its `A02S` level roll only to its own casts; Bernaoz's 9 s vampiric aura goes only to Bernaoz (any `A03P` caster used to get it); Vulfern and Bernaoz reset home at full HP when no hero is within 1500 for 10 s (owner decision); boss respawn is owned by the `Boss` module (one death handler, one timer per boss, `Boss.respawn(id)`).
- Skill books (block 8): each player has their own book dialog (a second player's book no longer rebuilt the first player's dialog), only the hero that used the book gains the level (it raised every hero of the player), candidates are that hero's profession skills (it listed the 6 Orc skills from `udg_SaveLoad_Abilities`, so Warlock and Enchantress could never use books), the ability's level count caps the tier, an unknown button no longer raises A02S, and the book comes back on Cancel, for base heroes and pets, and when no skill qualifies (it was lost).
- Professions (block 7): a data table replaces `Proff 1 Setup/Get` and the 10 disabled legacy triggers. The swap sets level and XP before moving the items, so items that need a higher level are no longer dropped, and items keep their slots; rejection messages go to the entering player, with one text each for wrong base hero, level and missing book (below level 10 used to be silent); pets and heroes that already have the profession are ignored in mentor rects; Warlock and Enchantress are obtainable; A01K deals the 150/200/250 its tooltip promises (the Death Coil base dealt half); A016 no longer damages computer-owned units or heals enemy players; Padshii's dead triggers, globals and preplaced unit are gone.
- Craft (block 5): recipes are `RECIPES` rows in `systems/craft.lua`, validated at load and init, instead of 6 parallel `udg_Recipe_*` arrays where a gap silently ended the scan. After a nested craft (the result completes another recipe) the outer scan no longer continues with its stale item-type list: every pass rescans the slots. The pet's open bag counts and pet pickups craft into the hero (owner decision); the result is created at the hero's feet and stays there when the hero is full (the old code created it at (0, 0) before adding it); the dead `ConditionalTriggerExecute(gg_trg_Recipe_Engine)` on a nil trigger is gone.
- Heals (block 3): one `Heal.apply` replaces the Bribe Heal Event (dead 0.05 s polling loop, disabled adjust triggers, `udg_NextHeal*` + `gg_trg_Heal_Unit`); every scripted heal (High Elf A000, A016, A01K, pet potion, Amatista life steal, Noaru bird) now shows a green `+N` of the actually healed amount and applies the source's heal power. The unused `YDHT` hashtable is gone.
- Boss and pet behaviour (after block 10): every respawned boss drops the preplaced unit's item table (Taro'zulag's I019 gate key and gold, Vulfern's gold and Berserk book, Bernaoz's gold) and Noaru carries I013/I007 again; a stale egg-cycle wait from a reset Amatista fight no longer starts a second cycle in the next fight; Amatista's Ensnare only targets enemies that exist (no nil targets with fewer than 4); `Vulfern1` retargets only living enemy units of user players (not itself or neutrals); pet "afraid" triggers react only to the hero and the pet, not to every unit of the owner; the pet town portal teleports on `SPELL_EFFECT`, so a cancelled cast does nothing; vote kick counts only exact `-yes` / `-no` (`-normal` was a No vote).
- Leak cleanup (block 10): pet, hero pick and hero respawn, creep respawn init, quests (forces per message, reward/effect locations, beorn blood effects), NecromsSpell/PetsStayNear, bosses (Vulfern group + location on every attack, Taro'zulag adds, Amatista and Noaru locations, groups, effects, Ensnare dummies), teleport and vote kick now use coordinates, local groups and forces and destroy their effects. Small fixes found on the way: the Amatista web effect stayed in the arena after a reset; Amatista's poison spawned its dummy at (0, 0) when no enemy was in the arena; the pet town portal destroyed whatever effect was created last; the Load Zone teleport never set the camera distance (it read `GetTriggerUnit()` in a dialog event); vote kick created a new multiboard per vote instead of updating the vote board.
- Item sets (block 6): tiers are recomputed from the distinct set items on the hero instead of +1/-1 stacks per pickup event in a hashtable keyed by handle id, so duplicate pieces and pet-carried pieces no longer count; dropping one of two sets that share A02V (Bandit, Huntress) no longer strips the bonus the other still grants; a set losing its tier no longer removes the A02V that the I01Q item itself gives; the asymmetric buff key (tooltip removed and re-added at the first piece) is gone.
- Spell/heal power (block 2): recomputed from the hero's slots instead of added/subtracted per event into `YDHT[GetHandleId(unit)]`, so recycled handles, missed or doubled events cannot leave stale values; pets no longer accumulate power.
- Items (block 4): one dispatcher replaces 10 pickup/drop triggers. Validation runs before craft, so a rejected item (bound to another player, level too high, slot taken, wrong hero) no longer completes a recipe, and only the first failing check shows its message. Bag switches no longer re-run validation, craft or gold coin. Partial charge stacking no longer creates charges (3 + 3 at limit 5 gave 5 + 2, now 5 + 1). Item binding is a Lua table keyed by the item object, swept of removed items, instead of a never-flushed hashtable keyed by handle id; a nested craft can no longer bind the wrong result through the shared `udg_IB_Item`.
- Attack damage (`Stats.attackDamage`, block 1): only real attack-bonus abilities count (the old helper read `ABILITY_ILF_ATTACK_BONUS` from every ability: +6 from `AInv`, +606 with `ratc`), and the primary attribute is no longer added twice (`BlzGetUnitBaseDamage` already includes it). Mana Strike and `-atk` now match real attacks.
- Damage engine (block 1): the PK/Bribe engine is replaced by `core/damage.lua`; it no longer depends on the damage printer's no-op trigger to boot, has no `antiRecursion` lock that could stay set, and no nil AOE group/timer.
- Bosses B2: Taro'zulag's three add waves are `Boss.define` phases, so they fire once per fight and again after a reset or respawn (they used to fire once per unit life and never re-arm, with life-event registrations piling up per respawn); a leash reset (no hero within 1500 for 10 s) brings it home at full HP and removes its adds; adds left alive by its death are removed when it respawns.
- Bosses B3: Amatista runs on the `Boss` module. Its egg cycle is one fight coroutine, so a reset or death ends it and nothing from an old fight (stale spider spawner, unchecked sleeps, center walk, ensnare) can act on the next one; every egg, spider, dummy and effect is owned by the fight and removed on reset or death wherever it stands (spiders that chased a hero out of the arena used to survive, the historical "unfarmable" bug); A040 is removed on reset; a wind walk that cannot reach its egg rect gives up after 20 s; poison and the life-steal mark only run during a fight. Amatista respawns after 240 s (owner decision) and the entry portal reopens with it.
- Taro'zulag phase 1 fires at 90 % of max HP (`atLife = 0.90`); the original 2900 was above the boss's 2515 max HP, so it never fired (owner decision 2026-11-28).
- Found by the in-game autotests: (Lua) every damage spell printed `Lua error` because the PK engine called `StringHash(nil)` outside a damage event; (Lua) no save code loaded in game because WC3 Lua integers are 32-bit and the codec's `0xFFFFFFFF` overflow guard became `-1`; after `-load` the pet did not follow (`udg_PetShow` written at `pid - 1`).
- Save/load rewritten (`systems/save_load/`): new tamper-proof, name-bound code format with version and 32-bit-safe checksum, saves XP inside the level and item charges, includes the items the old list missed, binds bag items to the right player, and validates every loaded value.
- Deleted the 8 `Quest * Old` triggers, which were disabled at init and never enabled.
- `-clear` clears only the caller's chat; profession errors go to the player who walked in.
- Repeatable quests 8, 10 and 11 replace their F9 quest log entry instead of adding a new one each cycle.
- Quest 5 keeps the caster and target across its 2 s wait, completes only once, and no longer leaks two forces per cast.
- Nature Strike deals (STR + AGI + INT) x (0.8 + 0.2 x level) x spell power, matching its 1.0–1.8 tooltip, after a projectile delay of distance / 800; the leaking timer is gone.
- Instance bosses (Amatista, Noaru): the hero count is recounted from living user heroes in the arena (`CountHeroesInArena`) on enter, leave and death instead of a drifting +1/-1 counter, hero death now counts, nothing resets after the boss died, the reset no longer restarts Amatista's egg cycle or costs Noaru 150 HP, Noaru's ultimate only counts adds that die in the arena, delayed teleports and add waves stop after a reset or death, and the debug texts are gone.
- Noaru (boss block B4): `Boss.define` with portals, respawn 240 s, fight-owned teleport (22 s), birds (35 s, one at a time) and ultimate (phase at 1000 HP, once per fight); the ultimate ends only on its own 5 wave adds, teleports no longer move the boss during it, Banish now lands before the boss turns invulnerable, old birds no longer fire into the next fight, and resets remove every sphere, bird, add and the Banish dummy.
- Removed Unit Event (`libs/unit_event.lua`): it never ran (no GUI Unit Indexer in the map) and was configured with `A002`, which in this map is Lightning Shield (item), so enabling it would have given every unit that ability.
- Bernaoz keeps the vampiric aura A03Q for 9 s after casting A03P (a recast extends it) and no longer destroys the shared `udg_TimerGlobal[1]`.
- 15 GUI sites destroyed `bj_lastCreatedGroup` (a Blizzard root group) instead of the group a YDWE helper returned, which leaked; they now destroy the real group. `Party` no longer leaks two locations per player pair every 3 s.
- Quest 6/7 reward item 4 is stored under the quest's index.
- `-d<1..6>` deletes the item in that slot from the player's own selected units.
- Unit custom value is owned by UnitDex alone: creep respawn keeps its slot in `CreepRespawnSlot[unit]`.
- Boss respawn: the death listener restarts the timers the respawn triggers watch (now owned by the `Boss` module).
- PK test commands and `-atk` only run when `DEV_MODE` (`src/core/config.lua`) is true; `-g `/`-l ` need a space so `-gameinfo`/`-getname`/`-load` no longer zero gold; `-ci`/`-cu` spawn at the selected unit instead of the local camera (desync).
- Inventory slot search and save code decoding looped forever in Lua where JASS hit the op limit.
- Handles created at script root, silent thread death on Lua errors, Condition/Filter leaks, `StartTimerBJ` desync (`src/core/`).
- Stacks (2026-12-02, fix/stacks): not verified in game: the engine still moves a dragged item into its target slot after the library removed the target stack in the order event (`items_stack_drag_merge_keeps_pet_bag` checks it).
