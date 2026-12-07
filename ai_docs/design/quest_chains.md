# Quest chains, trophies and zone gates (design, 2026-12-02)

Status: implemented 2026-12-02 on branch `feat/quest-chains` as amended by "Owner answers" (no chain stage); as built: `systems/quests_and_world.md` "Quest chains, trophies and zone gates". Q8 / Q10 / Q11 ported, Powder Run and the bandit reward items (`I588`-`I58D`) built 2026-12-03. Source: the owner's four `#claude` tasks in `Restoria ORPG/Для Claude.md`
("Квесты", from his notes in `1 Обзор/Обзор.md`):

1. Frozen Valley: boss quests as a chain, mob quests from other NPCs; The Deadly Way quest only after the Balar quest.
2. Bandit Camps 25-35: a chain after Noaru; in Middlestone King Alred gives the boss quest, Prince Noah and Erida the mob quests.
3. The gates into the zones (bandits, ice, Deadly Way) open once the chain quest is taken.
4. Trophies are the pass to the next chain: a boss killed without its quest drops its trophy (100 %), which lets you take
   the next boss's chain (Wolfern -> Bernaoz -> Amatista -> ...). Repeatable mob quests (spiders, owls, bandits) need no
   trophy; they open by a level window (from-to).

Legend in the tables: **exists** = in code today, **change** = exists but its rule changes, **new** = to build.
Decisions taken without the owner are marked **[default]** and repeated in "Open questions".

## 1. Model in one paragraph

Quests stay **global** (one state per quest for all players, as every quest in the map works today), so the chain is the
group's chain and the gates, which are global WC3 destructables anyway, follow it. Each boss is one **step** of one linear
chain across the game. A step's first quest is offered when its **pass** is met: the previous step's boss quest completed
in this game, or the previous boss's **trophy** carried by the approaching hero (consumed), or the approaching player's
saved **chain stage** already past the previous boss. Taking a zone's opening quest opens the zone's **gate** and its
**teleport button** for everyone, for the rest of the game. Mob quests need no pass: they are offered inside their level
window once their zone is open. The only new persistent state is one number per hero code: the chain stage.

## 2. The boss chain

Steps (`Chain.STEPS`, new, in order): `wolfern`, `bernaoz`, `amatista`, `noaru`, `cospar`, `askara`, `cronk`, `balar`,
`grif`. "Pass" lists what lets the step's first quest start; any one of the three is enough.

| Step | Giver (unit) | Quests in order (plan #, id) | Pass (first quest) | Trophy the boss drops | On accepting | Status |
|---|---|---|---|---|---|---|
| Wolfern | Kerso `gg_unit_h02I_0246` (Great Forest) | 1 Wolves [Part 1], 2 [Part 2], 3 Wolves [Raid] (kill `n004`) | none | `I02L` Wolfern Trophy, while Q3 not started | - | **done** |
| Bernaoz | Eydirsgul `gg_unit_h01Q_0026` | 4, 5, 6 Wild Forest [Raid] (kill `n00G`) | Q3 completed / `I02L` / stage >= wolfern | `I02K`, while Q6 not started | - | **done** |
| Amatista | King Alred `gg_unit_h02A_0101` (Middlestone) | 7 Spider Queen [Raid] (kill `n00E`) | Q6 / `I02K` / stage >= bernaoz | `I02J`, while Q7 not started | - | **done** |
| Noaru | King Alred -> Eydirsgul -> Stranger | 9 Battle Plans prt 1-3 [Raid] (kill `n008`) | Q7 / `I02J` / stage >= amatista | **new** Noaru Trophy, while Q9 not started | - | **done** |
| Cospar | King Alred | 12d `bc_orders` Sealed Orders [Part 1] (collect 3 Sealed Orders from `n00J`/`n00K`, 25 % while active), 12 `bc_cospar` The Bandit Lord [Raid] (kill `n000`) | Q9 / Noaru trophy / stage >= noaru | **new** Cospar Trophy, while `bc_cospar` idle | `bc_orders`: Bandit Camps gate + button | **done** |
| Askara | King Alred, then Dark Wizard `nwzd` (Frozen Valley town) | 15a `fv_road` The Frozen Road [Part 1] (visit Dark Wizard, at Alred), 15 `askara` Voice of the Valley [Raid] | `fv_road`: `bc_cospar` / Cospar trophy / stage >= cospar. `askara`: `fv_road` completed / stage >= cospar | **new** Askara Trophy, while `askara` idle | `fv_road`: Frozen Valley gate + buttons | **done** |
| Cronk | Dark Wizard | 16 `cronk` Pack Leader [Raid] | `askara` / Askara trophy / stage >= askara | **new** Cronk Trophy, while `cronk` idle | - | **done** |
| Balar | Dark Wizard | 17 `balar` Heart of Winter [Raid] | `cronk` / Cronk trophy / stage >= cronk | **new** Balar Trophy, while `balar` idle | - | **done** |
| Grif | Dark Wizard, then Warden Halvar `h5H0` (Gravewatch) | 20a `dw_road` [Part 1] (visit Halvar), 20b `dw_bones`, 20c `dw_choir`, 20 `dw_grif` [Raid]; Sister Maelin 20d `dw_sap` | `dw_road`: `balar` / Balar trophy / stage >= balar (owner task 1). Later parts: previous part completed | none until a chain follows Grif (Dunelands) | `dw_road`: Deadly Way gate + buttons | **done** |

Chain in one line: Wolfern (Kerso) -> Bernaoz (Eydirsgul) -> Amatista (Alred) -> Noaru (Alred) -> Cospar (Alred, opens
Bandit Camps) -> Frozen Road (Alred, opens Frozen Valley) -> Askara -> Cronk -> Balar (Dark Wizard) -> Deadly Way road
(Dark Wizard, opens The Deadly Way) -> Grif (Halvar).

Why the Frozen Valley chain starts at Alred: the Dark Wizard stands in Frozen Valley town, which is reached only by the
teleport button or the ice gate; if both open only on a quest the Dark Wizard gives, nobody gets in. A visit quest at
Alred ("go to the Dark Wizard"), the same shape as `dw_road`, opens the zone and hands the group over.

### Rewards and windows of the new chain rows **[default]**

| id | Name [tag] | Objective | Gold / XP | Accept from | Reward window | Item roll |
|---|---|---|---|---|---|---|
| `bc_orders` | Sealed Orders [Part 1] | collect 3 Sealed Orders (new quest item) | 900 / 3000 | 25 | 25-35 | none |
| `bc_cospar` | The Bandit Lord [Raid] | kill `n000` Cospar | 1200 / 5500 | 25 | 25-35 | Roadwarden Bulwark `I588` / Highwayman's Dirk `I589` / Exile's Prayer Orb `I58A` 10 % each (**done**) |
| `fv_road` | The Frozen Road [Part 1] | visit the Dark Wizard | 500 / 3000 | 33 | 33-45 | none |

Values from the vault drafts (`4 Локации/Квесты`, 12 and 12d); `fv_road` scaled down from `dw_road` (600 / 4000).

### Chain rows accept heroes above their window **[default]**

A chain row (one-shot, has a pass) can be accepted by any hero at or above its `minLevel`; gold and XP still go only to
heroes inside `[minLevel, level]`. Without this a level-38 group that skipped the bandits could never open Frozen Valley
(Sealed Orders 25-35 refuses them, the bandit gate stays shut, Cospar is unreachable, no trophy). Repeatables keep the
closed window. New QuestKit field: `acceptAbove = true` on chain rows. The legacy GUI quests 1-9 keep their windows
(their givers sit in open zones, so trophies always remain a way round).

## 3. Repeatable and one-shot mob quests

Offered with no pass and no trophy: the hero must be inside the window and the quest's zone must be open (section 5)
**[default]**. Exception (owner, 2026-12-07): in the Bandit Camps a giver's repeatables wait until that giver's one-time
quests are completed in this game (`pass = {quest = {...}}`, no trophy): Road Bounty after Hired Blades and Wanted Road
Bandits, Burgal Bounty and Powder Run after Recovered Goods. Repeat rule for all (as today): after the reward the row returns to idle with 0 kills and is offered again on
the next approach; no cooldown (creep respawn, 25 s + 0.1 s per level and only unseen, is the limiter); count `+ N` =
playing users at accept time.

| Plan / id | Giver | Mobs or items | Count | Window from-to | Gold / XP | Repeat | Zone gate | Status |
|---|---|---|---|---|---|---|---|---|
| 8 Spider Venom | Priestess of the Moon `h02D` (Middlestone) | `n00D` Poisonous spider | 3 + N | 10-20 (today 10-30, needs Q7 started) | 450 / 1200 | repeatable | none | **done** (`spider_venom`) |
| 10 Mysterious Energy | Ice Mage Rilai `h02C` | `n006` Sowuh | 5 + N | 15-27 (today 15-35, needs Q9 started) | 650 / 2500 | repeatable | none | **done** (`sowuh_energy`) |
| 11 Mysterious Rage | Stonebeard Garr `h005` | `n003` Wild Owl | 8 + N | 15-27 (today 15-35, needs Q9 started) | 650 / 2500 | repeatable | none | **done** (`owl_rage`) |
| 12a `bc_draenei` Hired Blades | Prince Noah `h02B` | `ndrd` `ndrf` `ndrw` `ndrs` (any draenei) | 5 | 25-35 | 600 / 1500, Exile's Vestments 15 % | one-shot | Bandit Camps | **done** |
| 12b `bc_wanted` Wanted Road Bandits | Prince Noah | `n00J` Bandit | 6 + N | 25-35 | 700 / 2000, Highwayman's Gloves 15 % | one-shot | Bandit Camps | **done** |
| 13 `bc_road` Road Bounty | Prince Noah | `n00J` Bandit | 8 + N | 25-35 | 700 / 2000 | repeatable | Bandit Camps | **done** |
| 12c `bc_goods` Recovered Goods | Erida `h029` | collect 6 Stolen Goods from `n00K` Burgal, 35 % while active | 6 | 25-35 | 800 / 2500, Roadwarden Hauberk 15 % | one-shot | Bandit Camps | **done** |
| 14 `bc_burgal` Burgal Bounty | Erida | `n00K` Burgal | 6 + N | 27-35 | 750 / 2200 | repeatable | Bandit Camps | **done** |
| 14a `bc_powder` Powder Run | Erida | collect 15 Black Powder from the inventory | 15 | 25-35 | 600 / 1800 | repeatable | Bandit Camps | **done** (`I587` drops from `n00J` / `n00K` at 75 % while active) |
| 18 `fv_ghosts` Restless Spirits | FV town NPC `npn5` (-17597, -8841) | `ngh2` Cold Ghost, `n019` Frost Wraith | 8 + N | 35-45 (today 25-45) | 900 / 4000 | repeatable | Frozen Valley | **done** |
| 19 `fv_guardians` Fallen Watch | FV town NPC `Efur` (-18009, -8544) | `ndmu` Fallen Guardian, `n01A` Frostbound Guardian | 6 + N | 37-45 (today 25-45) | 1000 / 4500 | repeatable | Frozen Valley | **done** |
| 21 `dw_skeletons` Bones of the Way | Warden Halvar | `n5C1` Bonewalker | 8 + N | 45-55 | 1200 / 6000 | repeatable | Deadly Way | **done** |
| 22 `dw_carrion` Carrion Hunt | Sister Maelin `h5M0` | `n5C4`, `n5C6` | 8 + N | 45-55 | 1400 / 7000 | repeatable | Deadly Way | **done** |
| 22a `dw_dust` Grave Dust | Sister Maelin | collect 20 `I540` Grave Dust | 20 | 45-55 | 1000 / 5000 | repeatable | Deadly Way | **done** |

Notes:
- Roadwarden Hask, the single giver of the vault drafts, is dropped: the owner's newer request splits the bandit quests
  between Alred (boss chain), Noah and Erida (mobs). The draft notes' `giver` changes with the implementation.
- The two Frozen Valley NPCs are the Player 9 units already standing in the town (stock `npn5` and `Efur`, not quest
  givers today) **[default]**; the owner may replace them with named NPCs in World Editor, the rows follow by type and spot.
- Q8, Q10 and Q11 move from the GUI arrays to `QuestKit` rows on the same givers (the legacy window is always
  `[Reward_Lvl - 20, Reward_Lvl]`, so 10-20 cannot be expressed there); their QMarks entries go.

## 4. Trophies

| Rule | Design | Code |
|---|---|---|
| Drop | 100 % from the boss's `Drops` row while its boss quest is idle (not taken, not done) and the next step's first quest is idle too (a trophy that opens nothing does not drop). Created on the ground at the death point like all boss loot, unbound. | `when` entries in `BOSSES` (exists for Wolfern, Bernaoz, Amatista via `questNotStarted`); new helper `questKitIdle(id)`; new rows `noaru` trophy, new boss row `cospar` (Cospar has no `Drops` row yet) |
| Who gets it in a group of 3 | One trophy per kill; whoever picks it up carries it. Quests are global, so one trophy opens the next chain for the whole group; the carrier is the one who walks it to the giver. | exists (drop) |
| What it unlocks | The first quest of the next step (table in section 2). Hero's six slots, then the pet's open bag, are searched (as QuestKit collect does). | change: legacy givers look only in the hero's slots |
| Consumed or kept | Consumed when it is the pass actually used: the quest's pass is not already met by the completed previous quest or by the player's stage. A trophy carried by a player who does not need it is kept. | change (legacy consumes always) |
| Effect on stage | Using a trophy raises the user's player to that boss's step (as if the boss quest was done). | new |
| Save / load | Trophies are items and survive the save code (`I02J`-`I02L` are in `ITEM_TYPES`; the five new ones are appended at the end). The pass itself also survives as the chain stage, so a player never needs to hoard trophies. | new item types via `objedit` copy of `I02L` |

New items (object data, `objedit copy-object I02L`, quest class, names as the legacy ones): Noaru Trophy, Cospar
Trophy, Askara Trophy, Cronk Trophy, Balar Trophy. Quest items of the bandit chain: Sealed Orders, Stolen
Goods (and Black Powder if the owner keeps Powder Run).

## 5. Zone gates

### Gate objects

Three gate destructables are already placed in `war3map.doo`; their zone is inferred from coordinates **[default]**:

| Zone | Gate | Position | Between | Opens when accepted |
|---|---|---|---|---|
| Bandit Camps | `LTg3` | (-9920, -5504) | Middlestone road and the camps (Cospar at -14336, -3968; teleport arrival `TP_bandits` -17200, -5136) | `bc_orders` |
| Frozen Valley | `ITg2` (ice gate) | (-12832, -7904) | Bandit Camps and the valley (valley starts at y -8570) | `fv_road` |
| The Deadly Way | `DTg3` | (-6848, -2176) | inside `gg_rct_DeadlyWaySouth`, by Way Gate 1 | `dw_road` |

The other placed gates are not part of this: `B004` Great Eastern Gate (Taro'zulag key `I019`, `OpenGates` in
`quests/events.lua`, stays as it is), `ATg2` / `ATg3` near the Stranger (Noaru's area).

### Rules
- **Global, per game.** A WC3 gate has one pathing state for all players (a per-player gate would desync), and the
  quests are global, so a gate opens for everyone, once, and never closes in that game. Players at different chain stages
  simply share the most advanced one's open zones; under-levelled heroes are protected only by the creeps.
- **Init**: found by type and position (as `CreateAllDestructables` finds `B004`), set invulnerable and closed; a missing
  gate is a `Lua error:` naming it, the rest works.
- **Opening**: on accepting the zone's opening quest (`QuestKit` `onAccept` hook, new), and at `-load` when the loaded
  stage is already past that quest's step (section 6) **[default]**. Message to all: `The gate to <zone> is open.`
- **Teleport buttons follow the gate** **[default]**: the teleport lands inside each zone, past its gate, so a locked gate
  with a free button locks nothing. A zone's buttons ("Bandit Camps" in dialog 2; "Frozen Valley" in dialogs 2 and 5;
  "The Deadly Way" in dialogs 2 and 4) are added only when the zone opens (the shared dialogs are rebuilt; they are
  global like the gate). Arrival rects, the Gravewatch respawn and the pet town portal are unchanged.
- **Terrain**: the gate must be the only walkable way in. Whether the owner's terrain around `LTg3`, `ITg2`, `DTg3` has
  a gap is checked in game (an autotest walks a hero to the far side with the gate closed).

## 6. Chain stage and save / load

- `Chain.stage[player]` = index of the last step the player has passed (0 = none). Raised (never lowered) when:
  a boss quest of that step is turned in (every playing player whose hero is at or above the quest's `minLevel`, paid or
  not); the player uses that boss's trophy; the player loads a code with a higher stage.
- Used only as a pass: at a giver, `stage >= previous step` meets the pass of the next step's first quest.
- **Saved** **[default]**: save format 3 appends one number (the stage) after the item slots; every `-save` writes the
  player's current stage. Version 2 codes load with a stage from the hero level (the last step whose zone top is below the
  level: Wolfern 6, Bernaoz 10, Amatista 15, Noaru 25, Cospar 35, Askara 39, Cronk 43, Balar 45, Grif 55); version 1 the same.
- Quest progress itself stays unsaved (as today): a half-done chain restarts at its step in a new game.

## 7. Edge cases

| Case | Behaviour |
|---|---|
| Late joiner (picks or loads a hero after the group moved on) | Gates and buttons already open; global quests in progress count his kills and pay him if in window; his stage rises at the next boss turn-in. |
| Load from save mid-chain, new game | His stage opens the gates of every zone up to it at load and meets the pass of the next step; the boss quests before it stay offered for the others (he may retake them; no reward outside their window). |
| `-load` in the same game | Stage = max(session stage, code stage); quest states untouched. |
| Player already past a boss (higher stage than the group's next step) | His stage meets the pass, so he can take the next quest for the whole group; with `acceptAbove` even above its window. |
| Hero above a chain row's window, no stage, no trophy | Accepts the chain row (`acceptAbove`), unpaid; or kills the boss of an open zone for its trophy. |
| Boss killed while its quest is active | Kill counts for the quest; no trophy. Killed after the quest is completed: no trophy. |
| Several trophies of one boss | Extra ones stay as items; only one is consumed, and only if needed. |
| Trophy in the pet's bag | Counts (hero slots first, then the pet's open bag). |
| Mob giver approached before its zone is open | No quest offered; line `The road to <zone> is closed. King Alred knows the way.` (Dark Wizard for The Deadly Way). |
| Tier-2 transition quests (Defender: Askara, Rider: Cronk, Sorcerer: Sowuh, ...) | Unchanged and personal, but their Frozen Valley and Bandit Camps targets need that zone open first. |
| King Alred carries legacy Q7 / Q9 and new QuestKit rows | Both in-range triggers fire on one approach (finishing Q9 may offer Sealed Orders in the same step). The QuestKit mark on Alred is hidden while a legacy King mark (`udg_Q_Mark` of Q7 / Q9) is shown, so two marks never stack. |
| Noah and Erida | Their permanent decorative "!" marks (`setup.lua`, never stored) are removed; QuestKit marks take over. |
| A player leaves | Gates stay open; his stage is in his last code only. |

## 8. Mapping to code

| Piece | Where | Status |
|---|---|---|
| Steps, stage, gate table, `Chain.passed(player, step)`, `Chain.raise`, gate find/open, teleport rebuild | new `src/quests/chain.lua` (in `build_order.txt` before the quest files; `Chain.init` from `trigger_init.lua` before `QuestKit.init`) | **done** (no stage: owner answer 3) |
| Row fields `pass = {quest = "<id>" or legacy = <n>, trophy = "<item>", step = "<step>"}`, `acceptAbove`, `zone = "<gate id>"` (mob rows wait for it), `onAccept(quest, hero)`; `nextQuest` skips rows whose pass or zone is not met; trophy consumed in `start` | `src/quests/quest_kit.lua` (`ROW_KEYS`, validation, `nextQuest`, `start`) | **done** |
| Bandit rows (Alred `bc_orders`, `bc_cospar`, `fv_road`; Noah, Erida givers and rows) | new `src/quests/bandit_camps.lua` | **done** |
| FV rows: `pass` on `askara` / `cronk` / `balar`, mob rows to the `npn5` / `Efur` givers, windows | `src/quests/frozen_valley.lua` | **done** |
| `dw_road` pass (Balar), `pass.quest` order of 20b / 20c / 20 / 20d | `src/quests/deadly_way.lua` | **done** |
| Legacy givers Q4, Q7, Q9: trophy search in pet bag, consume only if needed, stage as a pass | `q04_06_beorn.lua`, `q07_amatista.lua`, `q09_noaru.lua` conditions and accept blocks | **done** (no stage) |
| Q8, Q10, Q11 as QuestKit rows (no Q7 / Q9 condition, new windows) | `q08_poison.lua`, `q10_11_sovuhi.lua` replaced; `setup.lua` arrays and QMarks entries removed | **done** (`middlestone.lua`) |
| Trophy drops (`questKitIdle`, Noaru entry, Cospar row) | `src/systems/drops.lua` `BOSSES` | **done** (`Chain.trophyDrops`, one block) |
| Five trophy items, Sealed Orders, Stolen Goods (Black Powder) | `map/war3map.w3t` via `objedit`; appended to `SaveLoad.ITEM_TYPES` | **done** (`I580`-`I587`, Black Powder `I587` 2026-12-03; trophies and quest items not in `ITEM_TYPES`) |
| Save format 3 (stage), v2 stage from level | `src/systems/save_load/save_load.lua`, `tests/save_load_test.lua` | dropped (owner answer 3) |
| Gates `LTg3`, `ITg2`, `DTg3` lookup | `src/generated/destructables.lua` (next to `B004`) | **done** (`Chain.GATES`, `chain.lua`) |
| Zone buttons added on open | `src/systems/teleport.lua` (`Trig_Teleport_InitActions` split into a rebuild per dialog) | **done** |
| `OpenGates` (Taro key, `B004`) | `src/quests/events.lua` | untouched |
| Vault: quest notes, zone notes (givers, windows, chain) | `python3 tools/vault_export.py` after the code | not run (owner runs `vault_export.py`) |

Tests: plain (`tests/quest_kit_test.lua`: pass by quest / trophy / stage, trophy consumed only when needed, `acceptAbove`,
zone wait; `tests/save_load_test.lua`: v3 round trip, v2 stage from level); in game: `chain_trophy_opens_next`
(kill Askara idle -> trophy -> Cronk offered), `chain_gate_opens_on_accept` (gate pathing and teleport buttons per zone),
`chain_load_stage_opens_gates`, `bc_quest_*` per new row, `chain_dw_road_needs_balar`.

Effort: chain module, QuestKit fields and tests ~4 h; bandit rows and items ~4 h; legacy givers and Q8/Q10/Q11 port ~3 h;
gates, teleport, save v3 ~3 h; autotests ~3 h. About two working days.

## 9. Open questions for the owner

1. **Teleport buttons locked with the gate?** The teleports land past every gate, so without this the gates only close a
   walking shortcut. Default: yes, a zone's buttons appear when its gate opens.
2. **Mob quests before the zone opens?** Noah, Erida, the two Frozen Valley NPCs and the Deadly Way repeatables would
   send players to a closed zone. Default: offered only once the zone is open (still no trophy, only the level window).
3. **Save the chain stage in the code?** Without it every new game starts all chains from zero and a level-45 group must
   farm trophies boss by boss to reopen the gates. Default: yes (one number, format 3; old codes get a stage from level),
   and a loaded stage opens the gates it has passed.
4. **Are `LTg3` (-9920, -5504), `ITg2` (-12832, -7904), `DTg3` (-6848, -2176) the Bandit Camps, Frozen Valley and
   Deadly Way gates?** Inferred from positions. Default: yes; the terrain around each is checked for a way round.
5. **Bandit quests split** (replaces Roadwarden Hask): Alred gives Sealed Orders -> The Bandit Lord -> The Frozen Road;
   Noah gives Hired Blades, Wanted Road Bandits, Road Bounty; Erida gives Recovered Goods, Burgal Bounty, Powder Run.
   Default: as written.

### Owner answers (2026-12-02)

1. Yes: a zone's teleport buttons appear when its gate opens.
2. Yes: mob quests are offered only once their zone is open.
3. **No: the chain stage is not saved.** There is no stage state at all; every "stage >= X" pass in section 2 is dropped.
   A step's pass is the previous boss quest completed in this game or the previous boss's trophy. A loaded high-level
   group reopens zones by killing bosses for trophies.
4. Unsure. The implementer confirms each gate from `war3map.doo` position against the zone rects and the terrain, and
   reports the mapping with coordinates before wiring it.
5. Yes, as written.
