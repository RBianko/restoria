# Quests, world and game setup

Scope: `src/quests/**`, `src/world/**`, `src/game/**`. All code is machine-transpiled GUI triggers
(original JASS in `source/triggers/<Name>.j`). No YDLOC locals are used in this area.
Text marked "(unverified)" is inferred, not read from code.

## Files

| File | Triggers |
|---|---|
| `src/quests/setup.lua` | Setup System, Setup Quests QMarks, Setup Quests 1 to 10 |
| `src/quests/events.lua` | Quest onKill, OpenGates |
| `src/quests/q01_03_wolf.lua` | Quest 1/2/3 wolf |
| `src/quests/q04_06_beorn.lua` | Quest 4 beorn (+Old, +add), Quest 5 beorn (+Old, +action), Quest 6 beorn (+Old) |
| `src/quests/q07_amatista.lua` | Quest 7 Amatista (+Old) |
| `src/quests/q09_noaru.lua` | Quest 9 Noaru prt 1 (+Old), prt 2, prt 3 |
| `src/quests/chain.lua` | `Chain`: the boss chain steps, trophies, zone gates, see "Quest chains, trophies and zone gates" |
| `src/quests/quest_kit.lua` | `QuestKit`: data-driven quests (no GUI arrays, no TRIGSTR), see "QuestKit" below |
| `src/quests/frozen_valley.lua` | Frozen Valley quests [15]-[19] as `QuestKit` rows |
| `src/quests/bandit_camps.lua` | Bandit Camps quests [12]-[14] and The Frozen Road as `QuestKit` rows (King Alred, Prince Noah, Erida) |
| `src/quests/deadly_way.lua` | The Deadly Way quests [20]-[22] as `QuestKit` rows (givers found by type) |
| `src/quests/middlestone.lua` | Repeatable mob quests [8], [10], [11] as `QuestKit` rows (Priestess, Rilai, Garr) |
| `src/quests/tier2_transition.lua` | `Tier2Quests`: personal tier-2 transition quests, see "Tier-2 transition quests" |
| `src/quests/secrets.lua` | SecretAdd |
| `src/quests/azus_buff.lua` | Azus, AzusBuff |
| `src/world/environment.lua` | RainInForest, PustoshWater, NecromsSpell, TeleporterAnimation, PetsStayNear, SaveLoad Horse, DundeonCircles |
| `src/world/deadly_way_creeps.lua` | `DeadlyWayCreeps`: the five creep behaviours of The Deadly Way (Lua only, see "Deadly Way creeps") |
| `src/game/intro.lua` | Introduction Info, Info board content, Hash (dead) |
| `src/game/multiboard_rules.lua`, `src/game/multiboard.lua` | Player board: `PlayerBoard` (pure rows) and `PlayerBoardView` (painter), see "Player board" |
| `src/core/difficulty.lua` | `Difficulty` module (no GUI triggers left) |
| `src/game/player_events.lua` | Party, Friendly fire, Leave |

## Startup timeline

| When | What |
|---|---|
| map init (`RunInitializationTriggers`) | PustoshWater, SaveLoad Horse, DundeonCircles, Introduction Info (computes `udg_PlayersCount`), Info board content, SecretAdd |
| 1.0 s | RainInForest, player board built (`PlayerBoardView.build`) |
| 2.0 s | Setup System -> Setup Quests 1 to 10 -> QMarks |
| every 1 / 1.17 / 2.1 / 3 / 15 / 60 s | player board poll / TeleporterAnimation / NecromsSpell / Party / PetsStayNear / `Difficulty.update` |

`udg_Hash = InitHashtableBJ()` is inlined in `src/main/trigger_init.lua`; `InitTrig_Hash` (`intro.lua:42`) is never called.

## Quest framework ("By: Felipe Gormadoc" GUI quest system)

### Data model
- `udg_Number_Total_Quest = 9`. `udg_Quest_Index[n] = 100*n` (n = 1..9; 8 has no config since Q8 moved to `QuestKit`, its arrays stay 0). Every per-quest array is keyed by
  `udg_Quest_Index[n]`, never by `n` (the Old triggers break this rule, see below).
- Per-quest arrays set in `Trig_Setup_Quests_1_to_10Actions` / `..._11_to_20Actions` (`setup.lua`):
  `Quest_Giver_Unit`, `Quest_Reward_Lvl`, `Quest_Name`, `Quest_Description` (F9 text), `Quest_Dif` (tag: Part 1/Part 2/Raid/Repeatable),
  `Quest_DescriptionR` (objective line), `Quest_Icon`, `Creep_Name`, `Type_Creeps` (unit type to kill), `Kills_Total`,
  `Reward_Gold`, `Reward_Exp`, `Reward_Item1..6`. Also written but never read anywhere: `Item_As_a_Reward`, `Charges_Item1..6`, `Reward_Lumber`.
- Runtime arrays: `udg_Quest[]` (quest handle), `udg_Quest_Req[]` (current quest item), `udg_Quest_Part[]` (state), `udg_Kills_Actual[]`, `udg_Q_Mark[]` (overhead effect).
- Global messages: `udg_New_Quest_Message`, `udg_Complete_Quest_Message` ("Come back for your reward."), `udg_End_Quest_Message`, `udg_Quest_DescriptionR_End`.
- `Kills_Total` uses `udg_PlayersCount` once at 2 s (e.g. `5 + udg_PlayersCount`); it is never recomputed.
- Progress is **global, shared by all players** (one `Quest_Part` per quest, quest log entries are global).

### State machine (`udg_Quest_Part`)
`0` not started -> `1` in progress -> `2` objective done (set by Quest onKill or custom trigger) -> `3` rewarded.
Quest 9 uses extra steps (1 -> 2 -> 3 -> 4, see table). Repeatable quests reset to `0` after reward.

### Giver trigger pattern (every non-Old `Quest N ...` trigger)
- Event: `TriggerRegisterUnitInRangeSimple(trg, 150, <giver unit>)`.
- Condition: hero, not `U002` (Pet), plus a prerequisite (previous quest completed / trophy item / other quest's part).
- Action, `Part == 0`: if entering hero level is in `[Reward_Lvl-20, Reward_Lvl]` -> set Part 1, NPC dialogue (TRIGSTR),
  swap mark, `CreateQuestBJ` + `CreateQuestItemBJ`; else "Your level is outside this quest's range."
- Action, `Part == 2`: disable own trigger (not for repeatables), Part 3, complete quest, then reward:
  for players 1..7 that are PLAYING and whose `udg_HeroPlayer[i]` level is in the same window -> gold + XP (no distance check);
  others get "Your level is outside this quest's range, no reward.". Then 70 % chance to drop ONE of `Reward_Item1..6` (`GetRandomInt(1,6)`)
  at the triggering hero; empty slots drop nothing.
- Several triggers share one NPC and fire on the same approach in registration order, so finishing Q1 can immediately start Q2
  on the same approach (unverified, depends on engine evaluation order).

### Kill tracking: `Trig_Quest_onKillActions` (`events.lua:4`)
Any unit death. For each quest 1..9: if dying type == `Type_Creeps` and `Part >= 1` and `Kills_Actual < Kills_Total` ->
increment, print "You killed X/Y <Creep_Name>" to allies of the killer's owner. On reaching total: mark -> `QuestYellow1.mdx`,
quest item completed, new item "Come back for your reward", `Part += 1` (1->2, or 3->4 for Quest 9).
Quest 5 does not use it (`Type_Creeps` = 0); it counts spell casts in `Trig_Quest_5_beorn_actionActions`.

### Messages
- `QuestPlayerForce(p)` (`setup.lua`) is a cached one-player force for `QuestMessageBJ` / `DisplayTextToForce`; never destroy it.
- `QuestMessageAllies(p, type, text)` / `DisplayTextToAllies(p, text)` build the allies force of `p`, show the text and destroy it.

### Quest marks (overhead effects on givers)
- `QuestYellow0.mdx` / `QuestYellow0_Portrait.mdx`: available ("!"), set in QMarks and when a chain unlocks the next giver.
- `QuestYellow1_Portrait.mdx`: quest in progress (set on start).
- `QuestYellow1.mdx`: ready to turn in (set by onKill / Q5 action / Q9 steps).
- Initial marks (`setup.lua`): Q1 Kerso, Q4 Eydirsgul, Q7 King. The Priestess, Rilai, Garr, Prince Noah and Erida
  have `QuestKit` rows since 2026-12-02 and get their marks from `QuestKit` (the old permanent decorative marks are gone).

### Trophies
See "Quest chains, trophies and zone gates" below: every chain boss drops its trophy while its boss quest and the quest
the trophy opens are both idle; the legacy givers of Q4, Q7 and Q9 take it from the hero's slots or the pet's open bag
(`Chain.carries`) and use it up only when the previous quest is not completed (`Chain.useTrophy`).

## Quest table

Givers: Kerso = `gg_unit_h02I_0246` "Peasant Kerso"; Eydirsgul = `gg_unit_h01Q_0026` "Nature's Guardian Eydirsgul";
King = `gg_unit_h02A_0101` "King Alred"; Priestess = `h02D` "Priestess of the Moon"; Rilai = `h02C` "Ice Mage Rilai";
Garr = `h005` "Stonebeard Garr"; Stranger = `gg_unit_h009_0164` "Druid Stranger". (Priestess, Rilai and Garr are found by type and position, `quests/middlestone.lua`.)
N = `udg_PlayersCount` at 2 s.

### Text conventions
- Dialogue lines live in `war3map.wts` (legacy quests, `TRIGSTR_n` in the giver triggers) or in the `QuestKit` rows. Names, tags, objectives and counter names of the legacy quests are literals in `setup.lua`.
- The speaker label is the giver's name as its unit shows it, in gold: `|cffffcc00Kerso|r:`, `Eydirsgul`, `King Alred`, `Priestess of the Moon`, `Rilai`, `Garr`, `Stranger`, `Dark Wizard`.
- A line is 2-4 plain sentences, at most 280 characters (the original editor cut longer ones at 299, mid-sentence), ASCII apostrophes, no dashes. It names the target and the trophy in the unit's own spelling (`Wolfern`, `Sowuh`, `Poisonous Lands`) and claims nothing the mechanics do not do. The Stranger's line is the Noaru fight hint (birds heal him, the ultimate ends with its 5 adds); keep it true when that fight changes.
- Quest names are in title case; an objective is `Kill X` / `Collect X` with no colon and no full stop.

| # | Name [tag] | Giver | Prerequisite | Objective | Gold / XP | Lvl | Item pool | Trigger(s) |
|---|---|---|---|---|---|---|---|---|
| 1 | Wolves [Part 1] | Kerso | none | kill n001 Forest wolf x(5+N) | 100 / 100 | 0-20 | none (no item roll code) | `Quest_1_wolf` q01_03:1 |
| 2 | Wolves [Part 2] | Kerso | Q1 completed | kill n005 Old Wolf x(2+N) | 150 / 150 | 0-20 | none configured (roll runs, drops nothing) | `Quest_2_wolf` q01_03:64 |
| 3 | Wolves [Raid] | Kerso | Q2 completed | kill n004 Wolfern x1 | 150 / 200 | 0-20 | I00C, I00D, I008 | `Quest_3_wolf` q01_03:148; on finish puts "!" on Eydirsgul |
| 4 | Wild Forest [Part 1] | Eydirsgul | Q3 completed or carries I02L | kill n009 Beorn x(5+N) ("blood") | 200 / 250 | 0-20 | I00K, I00I | `Quest_4_beorn` q04_06:1; `Quest_4_beorn_add` (blood fx on beorn death) |
| 5 | Wild Forest [Part 2] | Eydirsgul | Q4 completed | start drops I011 "Wand of Healing"; cast A02Q (Polymorph base) on n007 Evil beorn x3 | 200 / 350 | 0-20 | I00A | `Quest_5_beorn` q04_06:179; `Quest_5_beorn_action` q04_06:337 (target killed, wand removed on completion) |
| 6 | Wild Forest [Raid] | Eydirsgul | Q5 completed | start drops I02D "ancient rune" at `gg_rct_Eidirsgul`; kill n00G Bernaoz x1 | 250 / 500 | 0-20 | I00K, I015, I01L, I01P, I01P (slot 4 lost, see bugs) | `Quest_6_beorn` q04_06:370; on finish "!" on King + portal-to-Middlestone text |
| 7 | Spider Queen [Raid] | King | Q6 completed or carries I02K | kill n00E Amatista x1 | 550 / 1550 | 10-30 | I00J, I00L, I01O (slot 4 lost) | `Quest_7_Amatista` q07:1; finish "!" on King for Q9 |
| 8 | Spider Venom [Repeatable] | Priestess | | | | | | `QuestKit` row `spider_venom` since 2026-12-03, see "Middlestone mob quests" |
| 9 | Battle Plans [Raid] | King | Q7 completed or carries I02J | prt1 King (Part 1) -> prt2 Eydirsgul, hero lvl <= 35 (Part 2, "Find the Stranger") -> prt3 Stranger, lvl <= 35 (Part 3, sets `Type_Creeps` = n008 Noaru x1) -> onKill Part 4 -> back to King | 1100 / 5500 | 20-40 | I02B, I02M, I028, I027, I02O, I021 | `Quest_9_Noaru_prt_1/2/3` q09 |
| 10 | Mysterious Energy [Repeatable] | Rilai | | | | | | `QuestKit` row `sowuh_energy` |
| 11 | Mysterious Rage [Repeatable] | Garr | | | | | | `QuestKit` row `owl_rage` |

Q9 prt1 start also puts "?" on Eydirsgul (stored in `udg_Q_Mark[udg_Quest_Index[91]]` = slot 0).

### "Old" triggers (all dead)
Each `InitTrig_*_Old` calls `DisableTrigger` and nothing in `src/` ever enables them (grep `EnableTrigger`).

| Trigger | File:line | Notes |
|---|---|---|
| Quest_4_beorn_Old | q04_06:89 | in-range Eydirsgul |
| Quest_5_beorn_Old | q04_06:266 | gave rune I02D on Q5 finish (new code gives it on Q6 start) |
| Quest_6_beorn_Old | q04_06:464 | |
| Quest_7_Amatista_Old | q07:94 | |
| Quest_9_Noaru_prt_1_Old | q09:97 | XP given in 10 chunks |

Old design: level window `Reward_Lvl[N]-10` (raw index), rewards every hero in the playable map via `ForGroupBJ`,
items dropped at map center, marks stored in `udg_Q_Mark[N]` instead of `[udg_Quest_Index[N]]`.

## QuestKit (`src/quests/quest_kit.lua`)

New quests are rows, not copied GUI triggers. The legacy quests 1-7 and 9 stay on the GUI arrays above (8, 10 and 11 are rows since 2026-12-03); QuestKit quests do not use `udg_Quest_*`, `Number_Total_Quest` or Quest onKill.

- `QuestKit.giver{id, type, x, y}`: an existing preplaced unit, found in `QuestKit.init` (from `trigger_init.lua`, right after Quest onKill) as the unit of `type` nearest to `(x, y)` within 64; without `x`/`y` it is the (first) unit of that type anywhere in the playable map (one NPC per type, used by The Deadly Way givers, whose placement belongs to another lane). One in-range trigger (150) per giver; heroes only, not the `U002` pet.
- A giver that is not on the map does not break the others (2026-11-30): `QuestKit.init` registers every found giver and the death handler, marks every quest whose `visit` target is missing as `blocked` (never offered, no available mark; `QuestKit.blockUnreachable`), then raises one `Lua error:` naming the missing givers (their own quests simply never start). Test: `tests/quest_kit_init_test.lua`.
- `QuestKit.define{id, plan, giver, name, tag, objective, icon, creep, <objective>, perPlayer, repeatable, level, minLevel, gold, exp, items, heroItem, startText, endText, onComplete}`; the optional `onComplete(quest, hero)` runs at the end of every turn-in. Exactly one objective:
  - `kill = {types}, count`: `kill` may list several unit types; total = `count` (+ `udg_PlayersCount` at accept time when `perPlayer`). Credit is by exact unit type.
  - `visit = "<giver id>"` (another giver): while `ACTIVE`, any hero walking up to that giver turns the quest in there (no `DONE` step). That giver shows the ready mark while the visit is open (refreshed when the visit starts; fixed 2026-11-30, `dw_quest_road_visit`). No `count`, no `perPlayer`.
  - `collect = {item = "<code>", count = N, from = {"<types>"}, chance = P}`: total = `count` (+ players when `perPlayer`). While `ACTIVE`, each death of a `from` type (not hidden) drops the item at its spot when `QuestKit.random() <= P` (percent, like `Drops`). Without `from` (and then without `chance`) it collects an item players already farm. Turn-in on approaching the giver: the hero's 6 slots, then its pet's slots (the open bag, as `Craft` counts them), charges taken in slot order (an item with 0 charges counts as one; a stack is reduced, an emptied one removed); short → "You have x/N `creep`" to the player and the approach goes on to start a quest.
- `minLevel` (integer, default `level - 20`): lower bound of the accept and reward window `[minLevel, level]`.
- `items = {{"<code>", chance}, ...}`: one roll on turn-in (`QuestKit.rollItem(list, random)`: one number in [0, 100] over the summed chances, so at most one item and each exactly its chance; the sum must be at most 100). The item is created at the turning-in hero's feet, bound to its owner (`Items.bind`). Pure, not `Drops.roll` (that one cascades: three 10 % entries would give 27.1 %, not 30 %).
- `heroItem = "<code>"`: one of that item for every hero the turn-in pays (in the level window), bound to that hero's player and put into its inventory (at its feet when full). `dw_grif` gives the Ultimate Tome `I2U1` this way. `QuestKit.unknownItems` probes it too.
- Validation at load (`assert`, the map script stops with the row id): unknown fields, unknown giver, not exactly one objective, non-integer `level`/`minLevel`, `minLevel` above `level`, `count` on a non-kill row, visit to itself or an unknown giver, malformed `collect` (unknown field, bad rawcode, count not a positive integer, `from` without a chance in (0, 100], a chance without `from`), malformed `items` (bad rawcode, chance not in (0, 100], sum above 100). At init `QuestKit.unknownItems(probe)` must find every collect and reward item type.
- State per quest: `IDLE` 0 -> `ACTIVE` 1 -> `DONE` 2 -> `COMPLETED` 3 (repeatables go back to `IDLE` with 0 kills). Visit and collect quests go from `ACTIVE` straight to the turn-in.
- One action per approach: turn in every open visit to this giver, every `DONE` quest and every `ACTIVE` collect quest the hero can hand in; only if nothing was turned in, start the next `IDLE` quest: one-shot rows before repeatables, the first one whose window holds the hero (if none does, the level message for the first `IDLE` one). So a repeatable is retaken on the next approach and never blocks a chain or a quest of another window. (For the Frozen Valley rows, all one-shots first and one window, this is the old "first `IDLE` row".)
- Same rules as the GUI quests: progress is global (one state per quest for all players); any death of a listed type counts while `ACTIVE`, the "You killed X/Y" line goes to the killer's allies (no line without a killer); on turn-in every PLAYING player 1..7 whose hero is in the window gets gold + XP wherever it is, others get "Your level is outside this quest's range, no reward.".
- One mark per giver, recomputed from its quests: ready (`QuestYellow1.mdx`) > available (`QuestYellow0.mdx`) > in progress (`QuestYellow1_Portrait.mdx`) > none.
- F9 entry per accept (`CreateQuest`, the previous one of the same quest destroyed), title `name [tag]`, description "Reward: Experience, Gold", objective item, then "Come back for your reward" when done.
- Progress (2026-12-07): the objective item reads `<objective> n/m` (`QuestKit.progressText`; a visit shows the plain
  objective), m = `q.total` with the per-player part, and the text is kept in `q.logText`. Kill quests: n = `q.kills`,
  updated on every credited death next to the "You killed n/m" line. Collect quests: n counts like the hand-in
  (`takePlan` over the hero's slots and its pet's open bag, charges, 0 charges = 1); the log is shared, so it shows the
  most any playing hero carries. A pickup or drop of an item an active collect quest wants schedules
  `QuestKit.itemsChanged(owner, typeId, picked)` on a 0 s timer (stacks merged, a dropped item gone): a pickup prints
  `<creep> n/m` (the picking player's hero) to the player's allies, both refresh the log. Pickups during a bag switch
  (`Items.switchingBags`) refresh the log without a line. Drop chances may be fractions (`chance = 12.5`).
- Chain fields (2026-12-02): `pass = {quest = "<row id>" | {"<row id>", ...} | legacy = <GUI quest number>, trophy = "<item>"}`: the row is
  offered only when that quest (with a list, every one of them; 2026-12-07) is completed in this game (legacy: `IsQuestCompleted`) or the approaching hero (or its pet's
  open bag) carries the trophy; the trophy is taken on accept only when the quest is not completed. `Chain.pass(step)`
  builds the pass of the step after a boss. `acceptAbove = true`: the row also starts for heroes above `level` (reward
  still only inside `[minLevel, level]`). `zone = "<world zone id>"`: the row waits for `Chain.isOpen(zone)`; an approach
  that finds only such rows prints `Chain.closedText` ("The road to <zone> is closed. <guide> knows the way."). `onAccept(q,
  hero)` runs after every accept (the opening quests call `Chain.open`). Rows without a pass are offered as before.
- Marks: "available" counts only rows that are idle, not blocked, in an open zone and whose pass quest is completed (a
  trophy pass shows no "!"). `QuestKit.refreshAll()` recomputes every giver (zone opened, legacy Q9 turned in). Giver
  fields: `hideMark = function` (King Alred hides his `QuestKit` mark while the legacy Q7 / Q9 marks are on him: Q9 not
  completed or Q7 in progress), `rename = "<name>"` (`BlzSetUnitName`, or `BlzSetHeroProperName` for a hero, at init).
- Inventory helpers: `QuestKit.carries(hero, typeId)`, `QuestKit.takeOne(hero, typeId)` (hero slots, then the pet's
  open bag). `QuestKit.unknownPasses()` lists passes naming a missing row or a repeatable one (never completed, so the
  row would never open); `QuestKit.init` asserts it is empty and
  probes the pass trophies with the other items.
- API for tests: `QuestKit.get(id)` (the row with `state`, `kills`, `total`, `minLevel`, `collectRow`, `rewardItems`), `QuestKit.approach(giverId, hero)`, `QuestKit.onDeath(dying, killer)`, `QuestKit.giverUnit(id)`, `QuestKit.giverMark(id)`, `QuestKit.random` (replaceable), `QuestKit.rollItem`, `QuestKit.takePlan(slots, typeId, count)`, `QuestKit.unknownItems(probe)`. Plain-Lua test `tests/quest_kit_test.lua` (visit, collect, minLevel and items on fixture rows; production rows: The Deadly Way, below; unverified in game).

### Frozen Valley quests (`src/quests/frozen_valley.lua`)
Givers (Player 9, index 8, the NPC owner, all preplaced in Icy Hills): `frozen_valley` the stock `nwzd` Dark Wizard at (-18466.5, -8899.8), next to the town teleporter `gg_unit_h021_0324`, speaker "Dark Wizard"; `fv_spirits` the stock `npn5` at (-17597.1, -8841.0) renamed "Spirit Warden"; `fv_watch` the stock hero `Efur` at (-18009.2, -8544.3) renamed "Watch Keeper" (names are placeholders until the owner places named NPCs; the rows follow by type and spot).

| Plan | id | Giver | Name [tag] | Objective | Count | Window | Pass / zone | Gold / XP |
|---|---|---|---|---|---|---|---|---|
| 15 | `askara` | Dark Wizard | Voice of the Valley [Raid] | kill `ndqp` Askara | 1 | 25-45, above too | `fv_road` completed | 1300 / 6500 |
| 16 | `cronk` | Dark Wizard | Pack Leader [Raid] | kill `nsw3` Cronk | 1 | 25-45, above too | `askara` or Askara trophy `I582` | 1500 / 7500 |
| 17 | `balar` | Dark Wizard | Heart of Winter [Raid] | kill `nfov` Balar | 1 | 25-45, above too | `cronk` or Cronk trophy `I583` | 1800 / 9000 |
| 18 | `fv_ghosts` | Spirit Warden | Restless Spirits [Repeatable] | kill `ngh2` Cold Ghost or `n019` Frost Wraith | 8 + N | 35-45 | zone `frozen_valley` | 900 / 4000 |
| 19 | `fv_guardians` | Watch Keeper | Fallen Watch [Repeatable] | kill `ndmu` Fallen Guardian or `n01A` Frostbound Guardian | 6 + N | 37-45 | zone `frozen_valley` | 1000 / 4500 |

The boss quests form the chain (section "Quest chains" below); the group reaches the Dark Wizard through The Frozen Road at King Alred. The "Alpha test completed" message moved from `balar` to `dw_grif` (owner, 2026-11-30). Tests: `frozen_valley_quest_askara` (accept, kill, ready mark, reward, not restartable), `frozen_valley_quest_ghosts` (both types count, reward, retake), `frozen_valley_quest_balar` (reward, no alpha message) in `autotest/tests/frozen_valley.lua`; they set the passes and open the zone they need and put them back.

### Middlestone mob quests (`src/quests/middlestone.lua`, 2026-12-03)
The legacy GUI quests 8, 10 and 11 as `QuestKit` rows (design `quest_chains.md` section 3): repeatable, offered by level window
only (no Q7 / Q9 condition, no trophy, no zone), same givers, texts, targets, counts and gold / XP. Givers by type and spot:
`priestess` `h02D` (149.8, 4957.4), `rilai` `h02C` (-447.8, 5212.1), `garr` `h005` (14.5, 5204.3). N = playing users at accept
time. The item roll keeps the legacy odds (70 % for one of six slots): 11.67 % per item, bound to the turning-in player (the
legacy roll was unbound).

| Plan | id | Giver | Name [tag] | Objective | Count | Window | Gold / XP | Item roll (11.67 % each) |
|---|---|---|---|---|---|---|---|---|
| 8 | `spider_venom` | Priestess of the Moon | Spider Venom [Repeatable] | kill `n00D` Poisonous spider | 3 + N | 10-20 | 450 / 1200 | I02E, I02F, I01M, I01N, I020 |
| 10 | `sowuh_energy` | Rilai | Mysterious Energy [Repeatable] | kill `n006` Sowuh | 5 + N | 15-27 | 650 / 2500 | I01S, I02R, I02T, I02V, I01T, I025 |
| 11 | `owl_rage` | Garr | Mysterious Rage [Repeatable] | kill `n003` Wild Owl | 8 + N | 15-27 | 650 / 2500 | I022, I01A, I02W, I02Q, I02X, I02S |

Tests: `tests/quest_chains_test.lua` (rows, windows, odds, a full cycle at the Priestess), autotests `ms_quest_spider_venom`,
`ms_quest_sowuh_energy`, `ms_quest_owl_rage` (`autotest/tests/middlestone_quests.lua`: refused below and above the window,
taken at its lower edge with no chain quest, real kills, ready mark, gold, a forced roll gives the first item, taken again).

### Bandit Camps quests (`src/quests/bandit_camps.lua`, 2026-12-02)
Givers in Middlestone (Player 9): `king_alred` `h02A` (-205.3, 5087.4), `prince_noah` `h02B` (-439.3, 4709.6), `erida` `h029` (86.3, 4601.3). Values from the vault drafts 12-14; Roadwarden Hask of the drafts is not used. N = playing users at accept time.

| Plan | id | Giver | Name [tag] | Objective | Count | Window | Pass / zone | Gold / XP |
|---|---|---|---|---|---|---|---|---|
| 12d | `bc_orders` | King Alred | Sealed Orders [Part 1] | collect `I585` Sealed Orders, dropped by `n00J` / `n00K` at 12.5 % while active | 3 | 25-35, above too | Battle Plans (Q9) or Noaru trophy `I580`; accept opens Bandit Camps | 900 / 3000 |
| 12 | `bc_cospar` | King Alred | The Bandit Lord [Raid] | kill `n000` Cospar | 1 | 25-35, above too | `bc_orders` | 1200 / 5500 |
| 15a | `fv_road` | King Alred | The Frozen Road [Part 1] | visit the Dark Wizard | 1 | 33-45, above too | `bc_cospar` or Cospar trophy `I581`; accept opens Frozen Valley | 500 / 3000 |
| 12a | `bc_draenei` | Prince Noah | Hired Blades [Part 1] | kill `ndrd` `ndrf` `ndrw` `ndrs` | 5 | 25-35 | zone `bandit_camps` | 600 / 1500 |
| 12b | `bc_wanted` | Prince Noah | Wanted Road Bandits [Part 2] | kill `n00J` Bandit | 6 + N | 25-35 | zone | 700 / 2000 |
| 13 | `bc_road` | Prince Noah | Road Bounty [Repeatable] | kill `n00J` Bandit | 8 + N | 25-35 | `bc_draenei` and `bc_wanted` completed; zone | 700 / 2000 |
| 12c | `bc_goods` | Erida | Recovered Goods [Part 3] | collect `I586` Stolen Goods, dropped by `n00K` at 17.5 % while active | 6 | 25-35 | zone | 800 / 2500 |
| 14 | `bc_burgal` | Erida | Burgal Bounty [Repeatable] | kill `n00K` Burgal | 6 + N | 27-35 | `bc_goods` completed; zone | 750 / 2200 |
| 14a | `bc_powder` | Erida | Powder Run [Repeatable] | collect `I587` Black Powder, dropped by `n00J` / `n00K` at 37.5 % while active | 15 | 25-35 | `bc_goods` completed; zone | 600 / 1800 |

Item rolls on turn-in (`items`, one roll, bound to the turning-in player): `bc_cospar` Roadwarden Bulwark `I588` / Highwayman's Dirk `I589` / Exile's Prayer Orb `I58A` 10 % each, `bc_draenei` Exile's Vestments `I58B` 15 %, `bc_wanted` Highwayman's Gloves `I58C` 15 %, `bc_goods` Roadwarden Hauberk `I58D` 15 %; the other rows roll nothing.

Reward items (2026-12-03, ops `tools/objops/feat-quest-leftovers_{w3a,w3t}.json`): level 30, 130 VP each (Item Value Points), unbound until the roll binds them, saved as 190-195. Since the Bandit sets (2026-12-03, `systems/game_systems.md` "Item sets") they are rare pieces of the Roadwarden (`I588`, `I58D`), Exile's (`I58A`, `I58B`) and Highwayman's (`I589`, `I58C`) sets, with a `Set: <name>` tooltip line; stats, level, rawcodes, save numbers and rolls unchanged. The third piece of each set is crafted from a Cospar recipe and Cospar's Seal:

| Item | Slot | Stats | VP | Recipe (Cospar recipe slot, one of three) |
|---|---|---|---|---|
| `I590` Roadwarden Helm | Head | +10 Strength, +150 Health, +3 Armor | 130 | `I593` + Cospar's Seal `I596` + Steel 4 |
| `I591` Exile's Prayer Beads | Neck | +5% Spell Power, +10 Intelligence, +100 Mana | 130 | `I594` + `I596` + Cloth 3 |
| `I592` Highwayman's Softsteps | Shoes | +5 Movement Speed, +10 Agility, +150 Health | 135 | `I595` + `I596` + Leather 4 |

Cospar's Seal `I596` (every Cospar kill, in his `always` group, count scaled by the kill's participants; stacks by the default limit, saved). The draft vendor Outfitter Bram and the drafts' Black Powder ingredient are not built (owner ruling). Saved as 196-202. Autotests `bs_*` (`autotest/tests/bandit_sets.lua`).

Reward item stats:

| Item | Slot | Stats | VP |
|---|---|---|---|
| `I588` Roadwarden Bulwark | Left Hand (shield) | +5 Armor (`A580`), +150 Health, +3 Strength | 132 |
| `I589` Highwayman's Dirk | Weapons (one-hand) | +20 Damage, +8 Agility, +4% Attack Speed | 132 |
| `I58A` Exile's Prayer Orb | Left Hand | +3% Spell Power, +3% Heal Power (`item_stats.lua`), +8 Intelligence, +100 Mana | 132 |
| `I58B` Exile's Vestments | Breast | +10 Intelligence, +150 Mana, +100 Health | 130 |
| `I58C` Highwayman's Gloves | Gloves | +10 Agility, +6% Attack Speed, +100 Health | 130 |
| `I58D` Roadwarden Hauberk | Breast | +4 Armor, +200 Health, +2 Health Regeneration (`A581`) | 130 |

Tests: `tests/quest_rewards_test.py` (level, name, slot, VP window, armor cap, tooltip numbers, save numbers, the rolls, every quest reward saved), autotests `bc_reward_items_level_and_stats`, `bc_quest_reward_roll` (`autotest/tests/bandit_quests.lua`, not yet run in game).

Black Powder `I587` (2026-12-03) is a quest item like Sealed Orders (a copy of `I544`, stacks to 25, not saved); it drops only while Powder Run is active, so the pouches are farmed alongside Road Bounty and Burgal Bounty. Erida offers Burgal Bounty before Powder Run (row order).
A giver's repeatables open only after that giver's one-time quests are completed (owner, 2026-12-07: before, one
approach after another handed out all six quests of Noah and Erida); autotest `bc_quest_repeatables_after_one_shots`.
Quest states are not saved: in a new game the one-time quests are offered again, so a hero who loads a save reopens
the repeatables by completing them (same windows as the repeatables, so he is never locked out); `-load` in the same game
leaves the states as they are. Autotest `bc_quest_powder_run` (`autotest/tests/bandit_quests.lua`, not yet run in game). King Alred's legacy Q7 / Q9 in-range triggers fire on the same approach as his `QuestKit` trigger, so turning in Battle Plans may offer Sealed Orders at once; Q9's turn-in calls `QuestKit.refreshAll()` so his mark appears.

## Quest chains, trophies and zone gates (`src/quests/chain.lua`, 2026-12-02)
Design: `design/quest_chains.md` with the owner's answers (no saved chain stage). Quests stay global; the chain is the group's.

Steps (`Chain.STEPS`): `quest` is the boss quest, `next` the first quest of the next step, the trophy is the pass to `next`.

| Step | Boss (`Drops` / `Boss` id) | Boss quest | Trophy | Opens |
|---|---|---|---|---|
| wolfern | `vulfern` | Q3 | `I02L` | Q4 |
| bernaoz | `bernaoz` | Q6 | `I02K` | Q7 |
| amatista | `amatista` | Q7 | `I02J` | Q9 |
| noaru | `noaru` | Q9 | `I580` Noaru Trophy | `bc_orders` |
| cospar | `cospar` | `bc_cospar` | `I581` Cospar Trophy | `fv_road` |
| askara | `askara` | `askara` | `I582` Askara Trophy | `cronk` |
| cronk | `cronk` | `cronk` | `I583` Cronk Trophy | `balar` |
| balar | `balar` | `balar` | `I584` Balar Trophy | `dw_road` |

- Pass: the previous boss quest completed in this game, or its trophy carried. Later parts of a step (`bc_cospar`, `askara`, `dw_bones` -> `dw_choir` -> `dw_sap` -> `dw_grif`) pass on the previous part only. Repeatable and one-shot mob quests have no pass, only their level window and their zone.
- Trophy drop (`drops.lua`, one block that appends an entry to each step's boss row, creating the `cospar` row): 100 %, `when = Chain.trophyDrops(step)`: the boss quest and the `next` quest are both idle (legacy: part 0; a missing row counts as not idle). One trophy per kill on the ground; the trophies are quest items, not in `SaveLoad.ITEM_TYPES` (not saved). Items `I580`-`I584` are `objedit` copies of `I02L`; `I585` Sealed Orders and `I586` Stolen Goods copies of `I544` (ops `tools/objops/feat-quest-chains_w3t.json`), `I587` Black Powder too (`feat-quest-leftovers_w3t.json`).
- Gates (`Chain.GATES`): placed destructables found by type within 64 of their spot at `Chain.init` (from `trigger_init.lua`, before `QuestKit.init`), made invulnerable and closed; a missing one is a `Lua error:` naming it and its zone opens on foot.

  | Zone (world zone id) | Gate | Spot | Opened by accepting |
  |---|---|---|---|
  | `bandit_camps` | `LTg3` | (-9920, -5504), on the east-west corridor from the draenei camp into the main camps | `bc_orders` |
  | `frozen_valley` | `ITg2` | (-12832, -7904), on the camps / valley border | `fv_road` |
  | `the_deadly_way` | `DTg3` | (-6848, -2176), in `gg_rct_DeadlyWaySouth` | `dw_road` |

  `Chain.open(zone)` opens the gate (`ModifyGateBJ`), shows "The gate to <zone> is open." to everyone, rebuilds the teleport dialogs and refreshes every giver mark; it never closes again in that game (`Chain.close` exists for tests). The pathing check of 2026-12-02 (`war3map.wpm` plus the placed trees and pathing blockers, gates blocked) found a walkable way round each gate: see `backlog.md`.
- Teleport buttons (`teleport.lua`, `Trig_Teleport_InitActions` is the rebuild): "Bandit Camps (30th level)" in dialog 2 only while `bandit_camps` is open; "Town: Icy Hills" in dialogs 2 and 5 only while `frozen_valley` is open; "Town: Deadway Camp" in dialogs 2 and 4 only while `the_deadly_way` is open (and its rect exists); "Frozen Fields (40th level)" in dialog 4 only while `frozen_valley` is open (and `gg_rct_TP_frozen_fields` exists). Closed buttons are `nil` in `udg_TeleportDbT*`.
- Tests: `tests/quest_chains_test.lua` (gate lookup and missing gate, buttons per gate, pass by quest / legacy / trophy, trophy kept when not needed, pet bag, `acceptAbove`, zone wait and line, repeatable window, trophy drop condition, every production row's window, giver, pass and zone, the whole chain table); autotests `chain_gates_placed`, `chain_gate_opens_on_accept`, `chain_mob_quest_waits_for_zone`, `chain_trophy_drops_when_idle`, `chain_trophy_opens_next` (`autotest/tests/quest_chains.lua`, written 2026-12-02, not yet run in game).

### The Deadly Way quests (`src/quests/deadly_way.lua`, 2026-11-30)
Givers by type, no coordinates: `dw_halvar` Warden Halvar `h5H0`, `dw_maelin` Sister Maelin `h5M0` (unit types and placement by the game lane; until they exist `QuestKit.init` reports them and their quests stay off). All rows `minLevel = 45`, `level = 55`; N = `udg_PlayersCount` at accept time. Creep types `n5C1`-`n5C7` and Grif `n5G0` come from the game lane. Items roll once on turn-in (`items`), bound to the turning-in player.

| Plan | id | Giver | Name [tag] | Objective | Count | Gold / XP | Item roll |
|---|---|---|---|---|---|---|---|
| 20a | `dw_road` | `frozen_valley` (Dark Wizard) | The Deadly Way [Part 1] | visit `dw_halvar`; pass: `balar` or Balar trophy `I584`; accept opens The Deadly Way | 1 | 600 / 4000 | none |
| 20b | `dw_bones` | `dw_halvar` | Restless Bones [Part 2] | kill `n5C2` Bone Pile | 6 + N | 1200 / 7000 | I502 Bonecarver 15 % |
| 20c | `dw_choir` | `dw_halvar` | Silence the Choir [Part 3] | kill `n5C5` Necrotic Acolyte | 5 + N | 1300 / 7500 | I504 Rotwood Staff 15 % |
| 20 | `dw_grif` | `dw_halvar` | The Fallen Tree [Raid] | kill `n5G0` Grif | 1 | 3000 / 28000 | I512 / I514 / I518 10 % each; an Ultimate Tome `I2U1` to every paid hero |
| 21 | `dw_skeletons` | `dw_halvar` | Bones of the Way [Repeatable] | kill `n5C1` Bonewalker | 8 + N | 1200 / 6000 | none |
| 20d | `dw_sap` | `dw_maelin` | Black Sap [Part 4] | collect 8 I544 Black Sap Vial, dropped by `n5C4`/`n5C7` at 35 % while active | 8 | 1500 / 8500 | I505 Wailing Censer 15 % |
| 22 | `dw_carrion` | `dw_maelin` | Carrion Hunt [Repeatable] | kill `n5C4` Plague Ghoul or `n5C6` Wailing Banshee | 8 + N | 1400 / 7000 | none |
| 22a | `dw_dust` | `dw_maelin` | Grave Dust [Repeatable] | collect 20 I540 Grave Dust (from the inventory) | 20 | 1000 / 5000 | none |

Chain (2026-12-02): `dw_road` needs Heart of Winter completed or the Balar trophy; `dw_bones`, `dw_choir`, `dw_sap`, `dw_grif` each need the previous part completed; every chain row accepts heroes above 55 (`acceptAbove`). The repeatables `dw_skeletons`, `dw_carrion`, `dw_dust` wait for the zone `the_deadly_way`. Turning in `dw_grif` ends the alpha: its `onComplete` shows the "Alpha test completed" message to everyone for 120 s. Tests: `tests/deadly_way_items_test.lua` (rows, windows, text length, reward and collect items exist), autotests `dw_quest_road_visit`, `dw_quest_bones_reward_item`, `dw_quest_sap_collect`, `dw_quest_dust_repeatable`, `dw_quest_grif_ends_alpha` in `autotest/tests/deadly_way_items.lua` (written, not yet run in game).
### Personal objectives (`QuestKit`, pure)
For per-player quests (no giver, no shared state): `QuestKit.compileObjectives(list, name)` validates
`{kill = {types} | collect = "<item>", count, label}` rows (unknown field, not exactly one kind, count not a positive
integer, bad rawcode, empty list → `assert` with the row name); `QuestKit.newProgress(objectives)` -> `{counts}`;
`QuestKit.creditKill(objectives, progress, typeId)` counts one death for the first unfinished kill objective listing the
type (returns its index); `QuestKit.handInObjectives(objectives, progress, slots)` hands in every collect objective the
slots fully cover (one slot entry never pays two objectives) and returns the removal plans (as `takePlan`) and the
handed-in indices; `QuestKit.objectivesDone(objectives, progress)`. Tested in `tests/tier2_quests_test.lua`.

### Tier-2 transition quests (`src/quests/tier2_transition.lua`, 2026-11-30)
Design and the 14 rows: `design/tier2_quests.md`. One row per tier-2 profession id in `QUESTS` (`id`, `name`, `icon`,
`objectives`, `startText`, `endText`), compiled at load (`Tier2Quests.compile`). Flow and gate: `systems/heroes.md`
"Tier 2".
- Gate: `Tier2Quests.install(professions)` sets `questDone` on every row of tier 2 or more without one (once, at load, on
  `Professions.list`). `Tier2Quests.atMentor(profession, hero)` is that hook: no record → start (mentor start line, "New
  Quest", objective lines, F9 entry) and refuse; record completed → open; else hand in collect objectives from the hero's
  slots then the pet's open bag, and if all objectives are done finish (end line, "Quest completed!") and open, otherwise
  list the open objectives and refuse. A row without a quest is refused.
- State: `records[player id][profession id] = {progress, completed, handle, items}`, in memory only (not saved; a new
  game restarts the quests, `-load` in the same game keeps them). Several quests per player may be open.
- Kill credit (`Tier2Quests.onDeath(dying, killer)`, from `Tier2Quests.init` on every unit death): not hidden; for the
  killer's owner and every player whose hero is alive within 1500 of the death; every open quest of that player gets
  `QuestKit.creditKill`, a progress line and, when everything is done, "Return to your mentor.".
- F9: one quest handle per player and quest, `QuestSetEnabled(handle, GetLocalPlayer() == owner)` so only the owner sees
  it (needs a multiplayer check); objective items show `x/N` and complete themselves.
- `Tier2Quests.init()` (from `trigger_init.lua` after `QuestKit.init`): probes the collect items (`I032`, `I033`, `I03I`)
  with `CreateItem`, registers the death handler and, with `DEV_MODE`, the chat command `-t2q` (finish the player's open
  transition quests).
- API: `get(id)`, `list`, `record(player, id)`, `atMentor`, `onDeath`, `complete(player, id)` (bypass), `reset(player,
  id)` (drops the record and its F9 entry), `install`, `unknownItems(probe)`.
- Tests: `tests/tier2_quests_test.lua` (data of all 14, gating, start/progress/turn-in, party credit, hand-in order,
  bypass, reset, a row without a quest); autotests in `autotest/tests/tier2_quests.lua` (all pass in game 2026-11-30; `KillUnit` without a killer is credited by distance, a second `I03I` stack merges into the held one):
  `tier2_quest_every_row_gated`, `tier2_quest_gate_<id>` per live tier-2 row (refused and started on the first visit,
  refused while open, swap after `complete`), `tier2_quest_level40_notice`, `tier2_quest_sorcerer_played` (50 real
  `n006` deaths near the hero, far and other types ignored, swap at the mentor), `tier2_quest_defender_played` (credited
  death of a spawned Askara, swap), `tier2_quest_dev_command`, `tier2_quest_collect_hand_in` (13 Frost Shards, 10 taken).

## OpenGates, Secrets, Azus

- **OpenGates** (`events.lua:36`): disabled at init; enabled by Taro'zulag's `onDeath` (`src/bosses/taro_zulag.lua`).
  Taro'zulag (`n00N`) drops `I019` "Key to the East Gate" (100 % on every kill, `Drops` row `taro`). Any unit entering
  `gg_rct_5lvlinst_enter` with I019 in any slot opens `gg_dest_B004_12312` "Great Eastern Gate". Key is not consumed, gate never closes.
- **SecretAdd** (`secrets.lua`): runs at init, `SetUnitInvulnerable(gg_unit_n00F_0106, true)` ("The bloody wolf", Neutral Aggressive).
  Nothing in `src/` ever makes it vulnerable again. That is the whole "Secrets" module.
- **Azus** (`azus_buff.lua:1`): when `gg_unit_h01P_0028` ("The Tree of Eternity Azus") picks up `I00E` "Talisman of the Forest"
  (preplaced item, `generated/items.lua:5`) -> `udg_AzusBuff = true`, prints "Azus: Thank you!" (TRIGSTR_2628).
- **AzusBuff** (`azus_buff.lua:18`): any unit uses item `I005` "Stone of Life" inside a 300x300 rect around Azus while
  `udg_AzusBuff` -> Azus casts `"innerfire"` on that unit (the ability on h01P is object data, unverified).

## Zones

### Frozen Valley (35-45, former Ice Hills)
Plan: `ai_docs/frozen_valley.md`. Town Icy Hills `gg_rct_Rect_083` (-18880,-9408); teleport arrival from Middlestone `gg_rct_TP_iceHills` (button "Town: Icy Hills", dialog title "Icy Hills"; rect and trigger names keep the old `IceHills` spelling). Zone arrival `gg_rct_TP_frozen_fields` (-14176, -17408)..(-13760, -17088), drawn by the owner in b004: button "Frozen Fields (40th level)" (`udg_TeleportDbT4[3]`), first in dialog 4 "Icy Hills" before the town buttons, shown only while the `frozen_valley` gate is open (2026-12-03). The level is the creep tier around it: the nearest creeps (about 1.6 km north) are `n019` Frost Wraith L40 and `n01A` Frostbound Guardian L42; the Overlord mentor `h2M7` (min level 40) stands 1.6 km south-east. A hero who dies there revives at `gg_rct_HeroSpawn1stVillage` like everywhere outside the Deadly Way. Test: `ff_teleport_button` (`autotest/tests/frozen_fields.lua`: no button with the gate closed, the button with it open, the click lands inside the rect, the centre is walkable, the "Frozen Fields" title shows, the respawn rect). Creeps (Neutral Aggressive, preplaced in `generated/units.lua`, respawned by `systems/creep_respawn.lua` like any creep), area x -18040..-10770, y -18180..-8570; the variants replace the originals south of y -14500 (towards Balar):

| Type | Name | Level | HP | Damage | Armor | Count |
|---|---|---|---|---|---|---|
| `ngh2` | Cold Ghost (ranged) | 35 | 525 | 93 + 1d11 (avg 99), cd 1.8 | 4 | 17 |
| `ndmu` | The Fallen Guardian (melee) | 37 | 800 | 68 + 2d2 (avg 71), cd 1.3 | 7 | 16 |
| `n019` | Frost Wraith (custom, from `ngh2`) | 40 | 670 | 120 + 1d11 (avg 126), cd 1.8 | 6 | 13 |
| `n01A` | Frostbound Guardian (custom, from `ndmu`) | 42 | 1025 | 88 + 2d2 (avg 91), cd 1.3 | 9 | 8 |

Scaled from the Bandit Camps creeps (`n00J` L32 630 HP, DPS 43, armor 5; `n00K` L33 475 HP, DPS 50, armor 3) by about +5 % HP and DPS per level, +1 armor per 2.5 levels. World bosses Askara (L37), Cronk (L41), Balar (L45): `systems/bosses.md`. Test: `frozen_valley_creeps` (`autotest/tests/frozen_valley.lua`).

### Deadly Way creeps (`src/world/deadly_way_creeps.lua`, 2026-11-30)
Design: `design/location_45.md` section 2. The module is driven by the type table `DeadlyWayCreeps.TYPES`; production values (object pass 2026-11-30): `bonewalker = "n5C1"`, `bonePile = "n5C2"`, `risen = "n5C3"`, `ghoul = "n5C4"`, `acolyte = "n5C5"`, `mendSpell = "A5C1"` (copy of `ANcl`: target none, follow-through 2.5 s, Ncl5 0, order `unholyfrenzy`), `banshee = "n5C6"`, `abomination = "n5C7"`. Verified in game.

Type table `DeadlyWayCreeps.TYPES` (every key optional; one unit code per role):

| Key | Value | Design id |
|---|---|---|
| `bonewalker`, `bonePile`, `risen` | unit codes, all three or none | `DW1`, `DW6`, `DW7` |
| `ghoul` | unit code | `DW2` |
| `acolyte` | unit code | `DW3` |
| `mendSpell`, `mendOrder` | Unholy Mending ability code (default stock `ANcl`) and its order string (default `"channel"`); only with `acolyte` | ability copy of `ANcl` |
| `banshee` | unit code | `DW4` |
| `abomination` | unit code | `DW5` |

`DeadlyWayCreeps.init()` (from `trigger_init.lua`, after the Respmob inits) validates the table with `DeadlyWayCreeps.compile` (unknown key, malformed code, one code in two roles, an incomplete chain, `mendSpell`/`mendOrder` without `acolyte` → error with the key) and registers `bonePile` and `risen` with `CreepRespawn.helper` (no slot, XP, gold or drop row). Without `mendSpell` the module adds stock `ANcl` to the acolyte and sets its fields at runtime; an ability already on the unit is used as it is.

Behaviours (numbers in `DeadlyWayCreeps.TUNING`; shares are of the victim's max HP; hero damage is `Damage.deal` elemental, so `Difficulty` scales it):
- **Reassemble**: a `bonewalker` death spawns a `bonePile` on the spot with a "Reassembling..." tag; the respawn slot moves to it (`CreepRespawn.handOff`). After 6 s a living pile is replaced by a `risen` unit at 50 % life (slot handed off again, the pile removed without a death event). A destroyed pile or a dead risen unit ends the chain, and its death starts the slot's respawn timer, so the creep comes back once.
- **Bloodfrenzy**: a `ghoul` death gives every living ghoul within 600 a stack (`SkillMarks` mark `dw_frenzy`, max 3, 12 s, refreshed): attack cooldown = base / (1 + 0.2 x stacks), base damage + round(base x 0.15 x stacks), as `UnitDeltas` fields `attackCooldown` / `baseDamage` under one key, so expiry and death take back exactly what was added. Bloodlust effect on both hands.
- **Unholy Mending**: an `acolyte` that is attacked or damaged by an enemy starts a loop: first try after 3 s, then every 10 s. Target: the most wounded Neutral Aggressive unit of its owner within 600 under 60 % life (itself included), else the nearest bone pile. The acolyte gets the no-target channel order; a green beam (`HWPB`) follows the target. `EVENT_PLAYER_UNIT_SPELL_FINISH` completes it: heal 35 % of the ally's max HP (`Heal.apply`) or raise the pile at once. Stun or silence end the channel in the engine; damage of 12 % of the acolyte's max HP during the channel drops the mend and removes the channel ability on a 0 s timer (`stop` does not end the cast; the ability is re-added on the next try).
- **Keening Wail**: a `banshee` that attacks or is attacked/damaged starts a loop: first after 4 s, then every 12 s. Target: the hero it last attacked if within 700, else a random player hero within 700 (`GetRandomInt` over the distance-sorted list). A 300 ring of purple effects marks the hero's spot; the banshee is held (`BlzPauseUnitEx`) for 1.5 s, then every player hero inside takes 8 % x heroes inside. A dead banshee cancels the wail.
- **Bile Burst**: an `abomination` death marks a 300 ring of green effects for 2 s, then every player hero inside takes 30 % and is slowed 30 % for 3 s (`UnitDeltas` field `moveSpeed`, key `dw_bile`, refreshed, not stacked). The corpse deals the damage (an `h01T` dummy if the corpse is gone).
- Ability loops stop when the creep dies, loses its role or no player hero is within 1 200; the next attack re-arms them. Player hero = alive hero of a user-controlled player, not the `U002` pet.

API: `DeadlyWayCreeps.init()`, `install(types)` (tests install a stock-type table and `install(DeadlyWayCreeps.TYPES)` afterwards), `active()` (the installed table), `channeling(unit)` (mend target or nil). Pure, in `tests/deadly_way_creeps_test.lua`: `compile`, `chainStep(link, event)`, `frenzyDeltas(baseCooldown, baseDamage, stacks)`, `mendBroken(taken, maxLife)`, `pickMend(candidates)`, `wailDamage(maxLife, heroesHit)`, `pickWailTarget(attacked, candidates, random)`, `burstDamage(maxLife)`.

Autotests (`autotest/tests/deadly_way.lua`, real types, pass in game 2026-11-30; creeps spawned on the quiet spot `gg_rct________________098`): `dw_bonewalker_reassembles`, `dw_bonepile_killed_no_rise`, `dw_bonewalker_respawn_once` (a placed `n5C1` with its respawn slot), `dw_ghoul_frenzy_stacks`, `dw_acolyte_heal_completes`, `dw_acolyte_interrupted_by_damage`, `dw_banshee_wail_scales`, `dw_abomination_burst`.

### The Deadly Way zone (45-55, provisional placement 2026-11-30)
Design: `design/location_45.md`. The island is walkable paint only (no cliffs or doodads yet); everything below was placed by an agent so the zone is playable before the owner terraforms, and every spot may move (move the `.doo` unit and its line in `generated/units.lua`, or the rect in wc3-forge and `generated/regions.lua`).
- Units (in `war3mapUnits.doo` and `generated/units.lua`): 58 creeps (Neutral Aggressive, 25 packs: Boneyard west, Carrion Fields north-east, Weeping Hollow east, Rotroot Barrens south), Grif `n5G0` on `gg_rct_GrifHome`; Player 9 (index 8): Warden Halvar `h5H0` (-12750, -23300), Sister Maelin `h5M0` (-13050, -23300), teleport assistant `gg_unit_h021_0535` (since moved by the owner to (-7516, 342)); Neutral Passive: Gravewatch Quartermaster `n5Q0` (-13248, -23616, sells `I017`, `I018`; the items agent appends the zone shop items and recipes), Gravewatch Spellbooks Vendor `n5B0` (-12544, -23616, sells `I2B1`, `I2B2`). Halvar, Maelin and the assistant carry `Avul`; the two shops are invulnerable as `ngme` copies.
- Rects: `gg_rct_DeadlyWay` (-16704, -29888)..(-8320, -22528) (whole island; its north-west corner also covers an empty tail of the Balar plateau), `gg_rct_GravewatchRespawn` (town centre), `gg_rct_TP_deadlyWay` (teleport arrival), `gg_rct_DeadlyWayTeleport` (dialog trigger next to the assistant), `gg_rct_GrifHome` (128 x 128 around Grif, (-15264, 2848)..(-15136, 2976): on 2026-11-30 the owner moved Grif off the island to (-15195, 2916), where the decorative fallen tree scene stood; the scene's 20 units are deleted).
- Travel (`systems/teleport.lua`): the zone's town is Deadway Camp (the vault's Gravewatch). Button "Town: Deadway Camp" (`DEADLY_WAY_BUTTON`) in dialog 2 (Middlestone, `udg_TeleportDbT2[4]`) and dialog 4 (Icy Hills, `udg_TeleportDbT4[2]`), both to `gg_rct_TP_deadlyWay`, added only when that rect exists and the zone's gate is open (2026-12-02). Dialog 5 `udg_TeleportDT[5]` "Deadway Camp" on `gg_rct_DeadlyWayTeleport` (`InitTrig_Teleport_DeadlyWay`; enter trigger skipped without the rect): "Town: Middlestone" → `gg_rct_TeleportT1T2`, "Town: Icy Hills" → `gg_rct_TP_iceHills`, Cancel.
- Respawn (`heroes/respawn.lua`): `Respawn.spawnRect(x, y)` picks the revive rect by the death spot: inside `gg_rct_DeadlyWay` → `gg_rct_GravewatchRespawn`, else `gg_rct_HeroSpawn1stVillage`; a missing rect falls back to the village.
- Autotests (`autotest/tests/deadly_way_world.lua`, pass in game): `dw_placed_counts` (counts, owners, respawn slots, invulnerable NPCs, Grif on its home rect), `dw_teleport_round_trip` (both zone buttons, the dialog 5 enter trigger, both return buttons; clicks run the move actions with patched `GetTriggerPlayer`/`GetClickedButton`), `dw_respawn_gravewatch` (the main hero killed in the zone revives at Gravewatch). Not tested in game: buying from the vendors (`IssueNeutralImmediateOrderById` is rejected even for the old `n01B`, see `libs.md`).

### World zones and zone titles (`world/world_zones.lua`, `world/zone_titles.lua`)
`WorldZones.LIST` is the named-area table (id, name, `town`, areas); an area is a map rect by global name or a `{minX, minY, maxX, maxY}` box. `WorldZones.at(x, y)` returns the first zone that contains the point, so towns are listed before the zones around them; a missing rect is skipped. Boxes are provisional (drawn from creep positions and teleport rects, 2026-12-02); the owner adjusts them in the table.

| id | Name | Town | Areas |
|---|---|---|---|
| `great_forest_town` | The Great Forest | yes | (-2304, -9984)..(1792, -6144) |
| `middlestone` | Middlestone | yes | (-2560, -768)..(2816, 5632) |
| `icy_hills` | Icy Hills | yes | (-20608, -10496)..(-17664, -8448) |
| `deadway_camp` | Deadway Camp | yes | (-9472, -128)..(-7168, 1664) |
| `wolf_forest` | Wolf Forest | | (-5376, -12800)..(-1024, -5888) |
| `deep_forest` | Deep Forest | | (-9728, -12544)..(-5376, -6400), (-5632, -17152)..(-3072, -12800) |
| `magic_grove` | Magic Grove | | (-10240, -17920)..(-5632, -12544), `SovuhArea` |
| `poisonous_lands` | Poisonous Lands | | (-3072, -17920)..(4096, -12800), `AmatistaArea` |
| `the_deadly_way` | The Deadly Way | | `DeadlyWay`, `DeadlyWaySouth` |
| `bandit_camps` | Bandit Camps | | (-19968, -7680)..(-10240, -1024), Draenei camp (-9472, -6144)..(-5120, -3840) |
| `frozen_fields` | Frozen Fields | | (-17664, -20320)..(-10336, -14500): the L40-42 creep tier south of y -14500 and `TP_frozen_fields`; Balar's lair stays Frozen Valley |
| `frozen_valley` | Frozen Valley | | `Rect_076` (snow weather rect) |

Titles: `ZoneTitles.init()` (from `trigger_init.lua`) polls `udg_HeroPlayer[1..7]` every 0.5 s (so pets never trigger it; dead heroes are skipped). `WorldZones.step(tracker, id, now)` decides: outside every zone the hero keeps its last zone; a new zone counts after `SETTLE` 1 s in it (border flicker never settles); a zone left less than `REENTRY` 20 s ago is not announced again. The title is a local TEXT frame centred at (0.45 of the screen height, x 0.4) through a 0.001 anchor frame, `ZoneTitles.SCALE` 1.7 (the default text size times 1.7; `BlzFrameSetFont` does not change a TEXT frame's size, `libs.md`), frame 0.8 x 0.08 on screen, over a black copy offset by `SHADOW` 0.0012 so it reads over snow; it fades in over `FADE_IN` 0.4 s, stays until `HOLD` 5 s and fades out over `FADE_OUT` 1.5 s (owner 2026-12-03: bigger and longer, WoW-style); town names in `WorldZones.TOWN_COLOR`. Seen on screen 2026-12-03 over grass, snow and town ("Poisonous Lands", "The Deadly Way" fit on one line). If the frame cannot be created, the name goes to `DisplayTimedTextToPlayer`. `ZoneTitles.last[playerId]` keeps the last announcement (tests), `ZoneTitles.forget(index)` resets a hero's tracker. Tests: `tests/world_zones_test.lua`; autotests `zone_rects_resolve`, `zone_title_on_entry` (`autotest/tests/world_zones.lua`).

## World / environment (`src/world/environment.lua`)

| Trigger | When | Effect |
|---|---|---|
| RainInForest | 1 s once | weather `RLlr` in `gg_rct_RainInForest1/2`, `RAlr` in `gg_rct_DruEffect`; `SetMapMusicRandomBJ("music")` |
| PustoshWater | init | `SetWaterBaseColorBJ(55, 85, 65, 0)` (map-wide water tint) |
| NecromsSpell | every 2.1 s | 4 preplaced `h01M` "Dami_Environment" units play "stand channel", a random one "spell attack", DeathCoil fx at `gg_rct________________029` |
| TeleporterAnimation | every 1.17 s | 4 `h021` teleport assistants play "spell attack" (the Gravewatch one only when placed) |
| PetsStayNear | every 15 s | critters nech/nfro/ndog/nrac move near profession NPCs (Vissarion, Corlian, Tormir, Lais) |
| SaveLoad Horse | init | 7 `h02J` Pack Horses colored red..green (player colors 1-7) |
| DundeonCircles | init | 2 `ncp3` circles colored green |

## Game setup (`src/game/`)

### Intro and info board (`intro.lua`)
- `Trig_Introduction_InfoActions`: 60 s welcome text (TRIGSTR_4412: "Welcome to the Restoria ORPG Alfa ... discord.gg/EEheePmYSa")
  and first computation of `udg_PlayersCount` (PLAYING slots among players 1..7).
- `Trig_Info_board_contentActions`: three required F9 entries: "Commands" (TRIGSTR_3215: `-zoom 1000-2500`/`-zm`, `-roll`, `-clear`,
  `-time`, `-gameinfo`, `-kick ...`), "Save/Load" (the slot commands `-save`, `-load`, `-saves`, `-delete`, `-load autosave`, `-autosave off/on`, `-load <code>`), "Restoria ORPG"
  (credits). Also `SetTimeOfDay(12)` and writes `udg_VKSetup[1] = 3`, `udg_VKSetup[4] = 1`.

### Player board (`multiboard_rules.lua`, `multiboard.lua`, 2026-12-07)
The top-right multiboard: player name, hero (icon + class), level, gear score (GS).
- Rows (`PlayerBoard`, pure, `tests/player_board_test.lua`): built at 1 s (`PlayerBoardView.build`), one fixed row per user slot 1..7
  that is PLAYING or LEFT at that moment (`PlayerBoard.slots`), in slot order; rows never move. `PlayerBoard.build(slots)` turns a
  snapshot per slot (`{id, name, color, left, hero = nil | {name, typeId, icon, level, items}}`, items = slot item type ids) into `{title, rows, widths}`.
  - Name: `GetPlayerName` cut at `#` (battle tag), in `udg_PlayerColor[id]`; grey (`|cff999999`) once the player left.
  - Hero: icon + class name (`GetUnitName` of `udg_HeroPlayer[id]` without colour codes: Man, Orc, Elf, Elfie, then the
    profession, e.g. Knight, Defender). Level: `BTNStatUp` + "Lvl N". GS: `BTNHumanArmorUpTwo` + "GS N".
  - No hero yet (nil, or a removed unit: type id 0): "-" in the three hero cells, no icons. A player who left: "left" in the hero
    cell, level and GS empty, no icons.
  - Hero icon: `BlzGetAbilityIcon(typeId)` when it returns a path that is not `BTNTemp`, else `PlayerBoard.HERO_ICONS` (the
    `uico` of every base and profession hero, pinned to `war3map.w3u` by `tests/player_board_icons_test.py`), else `BTNSelectHeroOn`.
  - Widths (`PlayerBoard.widths`, screen fractions): per column `chars x 0.0062 + 0.006`, plus 0.012 for an icon column; chars is the
    longest visible text in the column (colour codes stripped, UTF-8 counted by characters), at least 15 / 11 / 7 / 7 (a 15-character
    name, "Enchantress" / "Soul Warden", "Lvl 125", "GS 9999"). Set on every row of all four columns.
  - Title "Restoria ORPG" (Restoria in green).
- GS (2026-12-08, owner: "align GS with our Value Point system") = the sum of the Value Points of the equipment in the six
  hero slots (`PlayerBoard.gearScore(types)`): the painter reads each slot's item type (`GetItemTypeId`), `PlayerBoard.itemValue`
  looks it up in `ItemValues` (`src/generated/item_values.lua`, code -> VP, `tools/gen_item_values.py`, `ai_docs/tools.md`
  "Item values") and anything not in the table counts 0: elixirs, keys, trophies, recipes, resources, spellbooks, the
  Artifact-class items (`I005`, `I00E`, Magia, shards). The game never reads tooltips; a two-hand weapon counts its own 1.8 x
  VP, a unique its stat lines only. Typical kit: six level-10 items ~300, level 35 ~900, level 55 ~1400. `udg_HeroItemLevel[id]`
  mirrors GS (0 without a hero); nothing else reads it and GS is not saved. The pickup level gate still reads the item life
  (`systems/game_systems.md` "Equipment").
- Painter (`PlayerBoardView`): repaints every 1 s and, through a 0 s timer, after a hero level-up (`Events.onUnit`), any item change
  (`Items.onChanged`: pickup, drop, a move to the pet, `Items.refresh` after a profession swap or a load) and a player leaving. The pick,
  a profession swap and a load replace `udg_HeroPlayer[id]` (no event), so the poll or the item refresh picks them up. The board's
  `multiboarditem` handles are fetched once per row count and kept, so the text / icon / width diff creates no handles and may differ
  between clients (a stock unit name is localized). `PlayerBoardView.paint(model)`, `hold(on)`, `painted()`, `board()`, `slots()`
  serve the tests. `udg_MultiboardPlayers` is the board; `udg_MultiboardIndex` is no longer used.
- Display: `PlayerBoardView.show()` at build and from Party (`player_events.lua`) every 3 s (once per tick since 2026-12-10).
  Only one multiboard shows at a time, so another board can cover this one: `PlayerBoardView.cover(other)` makes `show()` do
  nothing until `PlayerBoardView.uncover()`, which shows the player board again; `covered()` serves the tests. The vote kick
  board is the only cover (`systems/game_systems.md` "Vote kick"); before it Party hid the vote board within 3 s.
- Autotests (`autotest/tests/player_board.lua`): `board_data` (board, title, rows, widths, logs `FACT board_unit_icon_native`),
  `board_after_pick` (GS = the table sum over the slots), `board_no_hero_and_removed_hero`, `board_follows_level_up`,
  `board_follows_items` (no equipment 0, an elixir and a recipe 0, ring pickup / drop / pickup, a two-hand, the ring moved to a
  pet; `udg_HeroItemLevel` and the cell follow), `board_follows_tier2_swap` (Knight to Defender), `board_screenshot` (capture `board`: seven fake rows, the board expanded).

### Difficulty (`core/difficulty.lua`, owner decision 2026-11-29)
- `Difficulty` module, one table keyed by n = playing user slots (`Difficulty.players()`: user-controlled slots in state PLAYING, clamped to 1..7). `Difficulty.init()` (from `trigger_init.lua`) counts at once, again 1 s after any player leaves and every 60 s (`Difficulty.update`); `udg_PlayersCount` follows n (quest kill totals and the multiboard read it; `Introduction Info` calls `Difficulty.update` instead of its own count, which also counted computer slots).

  | n | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
  |---|---|---|---|---|---|---|---|
  | `hostileDamage` | 0.7 | 0.85 | 1.0 | 1.0 | 1.1 | 1.15 | 1.2 |
  | `bossHp` = (n + 1) / 2 | 1 | 1.5 | 2 | 2.5 | 3 | 3.5 | 4 |
  | `creepHp` | 1 | 1 | 1.1 | 1.2 | 1.3 | 1.4 | 1.5 |

- Hostile damage: one `Damage.onBefore` handler multiplies every damage event whose target is owned by a user and whose source is owned by a non-user enemy of that user (attacks melee or ranged, spells, boss scripts and `Damage.deal` alike, each event once). Registered at init, after Balar's root handler (which zeroes the stock nova); the Block rule runs after every `onBefore` handler, so a block comes off the scaled hit.
- Boss HP: `Boss.maxHp` = `Boss.baseHp` x `bossHp[n]`, `Boss.playingUsers` = `Difficulty.players` (single source; applied when the boss is idle, see `bosses.md`).
- Creep HP: the creep set is the creep respawn set (`CreepRespawnSlot`, so no bosses, boss adds or dummies). `Difficulty.addCreep` registers a unit with its current max HP as base and sets `base x creepHp[n]` (rounded) keeping the life proportion: preplaced creeps when the respawn system starts, every respawned creep when it is created. When n changes, living registered creeps are rescaled from their base (no compounding); dead ones are skipped until they respawn.
- No attack speed scaling.
- Replaced (2026-11-29): `A04F` "Complexity SET DMG" (Trueshot `AEar` copy, area 99999, Ear1 −60/−30/−20/−10/0/+10/+20 % base attack damage by level, Ear2 melee flag = 1 so melee too) and `A04V` "Complexity SET AS" (Endurance `AOae` copy, area 99999, attack speed −30/−5/0/0/+10/(stock)/+20 %, movement 0) on the Neutral Aggressive dummy `gg_unit_nina_0795`, level = PLAYING slots 1..7 (computers too). As auras of a Neutral Aggressive unit they buffed every Neutral Aggressive unit on the map (creeps and bosses), attacks only, not spells or scripted damage. The abilities are no longer added; their object data stays (unused).
- Tests: `tests/difficulty_test.lua`, `tests/boss_test.lua`; autotests `difficulty_hostile_melee_damage`, `difficulty_hostile_ranged_damage`, `difficulty_old_auras_gone`, `difficulty_boss_hp_factor`, `difficulty_creep_hp_factor`.
- The only other player-count scaling in this area is `Kills_Total` (fixed at 2 s).

### Player events (`player_events.lua`)
- **Party** (every 3 s): for i in 1..7 and every player in `GetPlayersAll()`: if allied and both heroes within 2000 ->
  `ALLIANCE_SHARED_ADVANCED_CONTROL` on, else off; `ALLIANCE_SHARED_CONTROL` always off.
- **Friendly fire**: on `EVENT_PLAYER_UNIT_ATTACKED`, if attacker owner is ally of target owner (includes same player) -> attacker `"stop"`.
- **Leave** (Player(0..6)): 60 s message "... left the game. (game complexity will be adjusted)", `udg_VKSetup[5] -= 1`
  (vote-kick "Kick Requirements", `src/systems/vote_kick.lua:58`), removes all units of the leaver.

## How to add or modify a quest
New quests: add a `QuestKit.define` row (and a `QuestKit.giver` if the NPC has none), see "QuestKit". A transition quest for a new tier-2 profession: a row in `Tier2Quests` `QUESTS` with the profession's id. The steps below are for the legacy GUI quests.
1. Add config block in `setup.lua` (`udg_Quest_Number = n`, all arrays keyed by `udg_Quest_Index[udg_Quest_Number]`), bump `udg_Number_Total_Quest`.
   `Quest_Index` is filled only for 1..`Number_Total_Quest`.
2. Copy a giver trigger (Q3 for one-shot; repeatables are `QuestKit` rows only), change giver unit, prerequisite and TRIGSTR dialogue; add `InitTrig_*` to `src/main/trigger_init.lua`.
3. Kill objectives need nothing else (onKill handles them); other objectives must set `Part = 2` themselves (see Q5 action).
4. Add initial mark in QMarks if the quest is available from start.

## Suspicious code (not fixed)

### Bugs
1. ~~(fixed)~~ `setup.lua:189`, `setup.lua:210`: `udg_Reward_Item4[udg_Quest_Index[udg_RandomNumber]]` instead of `udg_Quest_Number`. At 2 s
   `udg_RandomNumber` is 0, so Q6 (`I02C`) and Q7 (`I00L`) slot 4 is written to index 0 and those quests roll "nothing" 1/6 of the time.
2. ~~(fixed)~~ `q04_06_beorn.lua:347-359`: Quest 5 action waits 2 s, then `KillUnit(GetSpellTargetUnit())`. Spell event responses are normally lost
   after a wait, so the target likely survives (unverified in this runtime). Casts during the wait can push `Kills_Actual` past 3 and run the
   completion block twice (duplicate "Come back" quest items). Message at :345 is Russian ("Вы зачаровали").
3. ~~(fixed)~~ `player_events.lua:53-54`: `DestroyGroup(bj_lastCreatedGroup)` after `YDWEGetUnitsOfPlayerMatchingNull`, which does not set
   `bj_lastCreatedGroup`: destroys an unrelated group created by some other BJ call and leaks the real one.
4. ~~(fixed)~~ Repeatable quests create a new quest object every cycle (`q08_poison.lua:20`, `q10_11_sovuhi.lua:20`, `:184`) and never destroy the old one,
   so the F9 log fills with completed duplicates.
5. `environment.lua:73-74`: `gg_unit_nrac_0522` gets two move orders; the second (near Kerso `h02I_0246`) overrides the first, so the Lais pet
   never stays near Lais. Likely a copy-paste error for another pet.
6. ~~`multiboard.lua:3,20-23`: row count = PLAYING players, but LEFT slots also take a row index -> writes past the last row if someone left
   before 1 s. `GetHeroProperName(nil)` is called before a hero is picked (behavior unverified).~~ (2026-12-07, "Player board": one row per slot, nil and removed heroes guarded.)
7. `events.lua:14,19`: onKill counts any death of the type (killer may be a neutral or nil); `GetOwningPlayer(GetKillingUnitBJ())` with no killer
   passes nil to `ForceEnumAllies` (unverified effect).
8. Quest giver conditions mix `GetEnteringUnit()` and `GetTriggerUnit()` for an in-range event (e.g. `q01_03_wolf.lua:5` vs `:12`, `:152`);
   all quests rely on `GetEnteringUnit()` being valid there (unverified).

### Leaks
9. ~~Every `YDWEGetPlayersAlliesNull` / `YDWEGetForceOfPlayerNull` creates a force that is never destroyed~~ (block 10: one cached force
   per player, `QuestPlayerForce(p)`, and `QuestMessageAllies` / `DisplayTextToAllies` create and destroy the allies force; `quests/setup.lua`).
10. ~~Periodic location/group/rect leaks~~: Party (fixed earlier); NecromsSpell, PetsStayNear, AzusBuff, reward `CreateItemLoc`, Eidirsgul
    effect and item (block 10: coordinates only).
11. ~~`q04_06_beorn.lua`: 3 blood effects per beorn death never destroyed~~ (block 10). ~~`setup.lua:47-48`: marks on Prince Noah / Erida never
    stored~~ (removed 2026-12-02, `QuestKit` marks them).

### Dead or duplicated code
12. ~~(deleted)~~ The 8 `*_Old` triggers (~450 lines, table above) are disabled and never enabled. They also contain bugs that would surface if re-enabled:
    `GetEnumPlayer()` inside `ForGroupBJ` (nil player for gold, e.g. `q04_06_beorn.lua:94`), `udg_Quest_Reward_Lvl[4]` raw index (= 0),
    `bj_wantDestroyGroup = true` set after the `ForGroupBJ` call (`q04_06_beorn.lua:302`), Q11 Old has no event (`q10_11_sovuhi.lua:325`).
13. `intro.lua:39-44`: `InitTrig_Hash` and `--TESH` comments, never called. `intro.lua:30-31`: `udg_VKSetup[1]/[4]` are overwritten later by
    VKSetup (`vote_kick.lua:19,47`), which runs after Info board content in `RunInitializationTriggers`.
14. `Item_As_a_Reward`, `Charges_Item1..6`, `Reward_Lumber` are write-only. Q2 runs the item roll with an empty pool.
15. ~~`q10_11_sovuhi.lua:200-201`: `QuestSetCompleted` called twice~~ (file gone, 2026-12-03). Q9 completion sets
    `Part = 3` after `4` (`q09_noaru.lua`, completion block), harmless because the trigger is disabled.
16. ~~Party calls `MultiboardDisplayBJ` 7 times per tick inside the loop~~ (once per tick after the loop since 2026-12-10);
    Party iterates every player slot in `GetPlayersAll()`, including slots with no `udg_HeroPlayer`.

### Leftovers in strings
17. TRIGSTR_4926 (Old) is a developer "Alfa test completed, mail me" message with an e-mail address; the live one is the `balar` row's `onComplete`.
    Typos left only in strings of the dead Old triggers: "Aydirsgul" (4903), "Tthe" (4936).
